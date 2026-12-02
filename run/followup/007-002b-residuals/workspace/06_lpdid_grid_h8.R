#!/usr/bin/env Rscript -I
# LP-DiD grid for living update.
# 32 cells = {CBP-2023, QCEW-2025} x {MSCZ, BCP} x {unweighted, pop-weighted}
#          x {full-window, varying-window} x {all years, ex 2020-21}
# h=0 to min(8, max supported); per-horizon weight decompositions.
# Regressions: feols(lemp75_dif[h] ~ lmw_dif[h] | pair_id_num^year, cluster=~statefips)
#              (following DRBS spec; JNR uses lemp75_difh ~ lmw_difh + ... + lemp75_L1 | ...)

suppressPackageStartupMessages({
  library(fixest); library(dplyr); library(tidyr); library(ggplot2)
})

WS  <- "/workspace/eval/followup/007-002b-residuals/workspace"
OUT <- "/workspace/eval/followup/007-002b-residuals/results"
FIG <- "/workspace/eval/followup/007-002b-residuals/results/figures"
dir.create(OUT, showWarnings=FALSE, recursive=TRUE)
dir.create(FIG, showWarnings=FALSE, recursive=TRUE)

# ============================================================
# Load event datasets
# ============================================================
cat("Loading event datasets (h8 construction)...\n")
cbp_bcp   <- read.csv(file.path(OUT, "events_cbp_bcp_2023.csv"),  stringsAsFactors=FALSE)
cbp_mscz  <- read.csv(file.path(OUT, "events_cbp_mscz_2023.csv"), stringsAsFactors=FALSE)
qcew_bcp  <- read.csv(file.path(OUT, "events_qcew_bcp_2025.csv"), stringsAsFactors=FALSE)
qcew_mscz <- read.csv(file.path(OUT, "events_qcew_mscz_2025.csv"),stringsAsFactors=FALSE)

for (nm in c("cbp_bcp","cbp_mscz","qcew_bcp","qcew_mscz")) {
  df <- get(nm)
  df$year       <- as.integer(df$year)
  df$statefips  <- as.integer(df$statefips)
  df$pair_id_num <- as.numeric(df$pair_id_num)
  assign(nm, df)
}

cat("Row counts: CBP BCP", nrow(cbp_bcp), "MSCZ", nrow(cbp_mscz),
    "QCEW BCP", nrow(qcew_bcp), "MSCZ", nrow(qcew_mscz), "\n")

# ============================================================
# Determine max horizon for each panel
# ============================================================
# Full-window: use lepop75_difN; varying-window uses dif4..dif9
# DRBS (full-window): event must have dif4..dif9 all defined (uses lepop75_dif9 as criterion)
# Varying-window: include obs with dif4+, up to whatever horizon available.
# For LP-DiD at horizon h, the outcome is lemp75_dif[h+4] (dif4=h0, dif5=h1, ..., dif9=h5)
# Then extending: dif9=h5 is the standard max for a 5-year post-window.
# With extended data (CBP through 2023, QCEW through 2025), there are more years.
# DRBS uses outcomes indexed 4-9 (dif3=reference period base, dif4=h=0 (year of event),
# dif5=h=1, ... dif9=h=5). For extended data we can support h=0..8 if data covers it.

# The dif variables in the event data:
# dif1: L3-L1 (pre-trend test at -3)
# dif2: L2-L1 (pre-trend at -2)
# dif3: 0 (reference at -1 = t-1, normalised)
# dif4: Y0-L1 (h=0: year of event)
# dif5: F1-L1 (h=1)
# ...
# dif9: F5-L1 (h=5)

# For the living update with more years:
# Supported post-horizons from the data:
# CBP 2023, QCEW 2025: the endy-based restriction means:
#   dif9 is NA for year in seq(endy-4, endy)
#   So the last post-period is endy-5 to endy (varying), or endy-5 to endy-4 (last g5 year)
# Max h supported: 5 (same as original) since we still have only 5 lead indicators

# Actually h is determined by how many _dif_ variables are computed (dif4..dif9 = 6 horizons, h=0..5).
# With n_leads=5 in the R code, we always get dif4..dif9.

# Check available dif variables
dif_vars <- grep("^lemp75_dif[0-9]+$", names(cbp_bcp), value=TRUE)
cat("Available dif vars:", dif_vars, "\n")

# h mapping: dif4=h0, dif5=h1, dif6=h2, dif7=h3, dif8=h4, dif9=h5
# pre-event: dif1=pre3, dif2=pre2, dif3=0 (reference)

# ============================================================
# Cell definition
# ============================================================
cells <- list(
  list(source="cbp", design="bcp",  df_name="cbp_bcp",   unit_var="pair_id_county",  endy=2023),
  list(source="cbp", design="mscz", df_name="cbp_mscz",  unit_var="pair_id_czstate", endy=2023),
  list(source="qcew",design="bcp",  df_name="qcew_bcp",  unit_var="pair_id_county",  endy=2025),
  list(source="qcew",design="mscz", df_name="qcew_mscz", unit_var="pair_id_czstate", endy=2025)
)

# ============================================================
# LP-DiD runner
# ============================================================
run_lpdid_cell <- function(df, cell, weighted, full_window, ex_covid) {
  df <- df

  # COVID exclusion
  if (ex_covid) df <- df %>% filter(!year %in% c(2020, 2021))

  # Full vs varying window (for h=0-5 continuity: same full-window filter as before)
  if (full_window) {
    df_use <- df %>% filter(!is.na(lemp75_dif9))
  } else {
    df_use <- df  # varying window: include obs with any dif4..dif12
  }

  # Weights
  wt_col <- if (weighted) "pop" else NULL

  # With n_leads=8: dif4=h0, dif5=h1, ..., dif9=h5, dif10=h6, dif11=h7, dif12=h8
  max_h <- 8

  # Pre-trend vars: dif1 (pre-3), dif2 (pre-2)
  # Post: dif4 (h=0) .. dif12 (h=8)
  h_seq <- 0:max_h  # h=0..8

  results <- list()
  weight_decomp <- list()

  for (h in h_seq) {
    dif_num <- h + 4  # h=0 → dif4, h=5 → dif9
    y_var   <- paste0("lemp75_dif", dif_num)
    x_var   <- paste0("lmw_dif",    dif_num)

    # Pre-trend x vars (use same horizon for lmw)
    # For event study: include pre-trend test vars
    pre_x1 <- "lmw_dif2"  # pre-2
    pre_x2 <- "lmw_dif1"  # pre-3

    if (!y_var %in% names(df_use) || !x_var %in% names(df_use)) next
    if (sum(!is.na(df_use[[y_var]])) < 50) {
      cat("  h=", h, ": insufficient obs, skipping\n")
      next
    }

    df_h <- df_use %>%
      filter(!is.na(.data[[y_var]]), !is.na(.data[[x_var]]),
             !is.na(pair_id_num), !is.na(year))

    if (nrow(df_h) < 100) {
      cat("  h=", h, ": only", nrow(df_h), "obs, skipping\n")
      next
    }

    # Formula: outcome ~ MW_dif | pair_id_num^year  (pair×year FE)
    # State-clustered SEs
    formula_str <- paste0(y_var, " ~ ", x_var, " | pair_id_num^year")

    tryCatch({
      if (!is.null(wt_col) && wt_col %in% names(df_h)) {
        wts <- df_h[[wt_col]]
        wts[is.na(wts) | wts <= 0] <- 1
        fit <- feols(as.formula(formula_str), data=df_h, weights=wts,
                     cluster=~statefips, warn=FALSE, notes=FALSE)
      } else {
        fit <- feols(as.formula(formula_str), data=df_h,
                     cluster=~statefips, warn=FALSE, notes=FALSE)
      }

      s <- summary(fit)
      coef_val <- coef(fit)[x_var]
      se_val   <- se(fit, cluster=~statefips)[x_var]
      n_obs    <- nobs(fit)
      n_clust  <- length(unique(df_h$statefips[!is.na(df_h$statefips)]))

      results[[length(results)+1]] <- data.frame(
        h=h, coef=coef_val, se=se_val,
        ci95_lo=coef_val - 1.96*se_val,
        ci95_hi=coef_val + 1.96*se_val,
        n_obs=n_obs, n_clusters=n_clust,
        stringsAsFactors=FALSE
      )

      # Per-horizon weight decomposition
      # For event pairs active at this horizon, record event year counts and weights
      df_h$event_obs <- df_h$event_combined == 1
      ew <- df_h %>% filter(event_obs) %>%
        group_by(year) %>%
        summarise(
          n_events = n(),
          pop_weight = if (!is.null(wt_col) && wt_col %in% names(df_h)) sum(.data[[wt_col]], na.rm=TRUE) else NA_real_,
          .groups="drop"
        ) %>%
        mutate(h=h)
      weight_decomp[[length(weight_decomp)+1]] <- ew

    }, error=function(e) {
      cat("  h=", h, ": error:", conditionMessage(e), "\n")
    })
  }

  list(
    results = if (length(results)>0) bind_rows(results) else data.frame(),
    weight_decomp = if (length(weight_decomp)>0) bind_rows(weight_decomp) else data.frame()
  )
}

# ============================================================
# Run all 32 cells
# ============================================================
grid_results <- list()
weight_decomps <- list()

for (cell in cells) {
  df <- get(cell$df_name)
  df$pair_id_county <- if ("pair_id_county" %in% names(df)) df$pair_id_county else df$pair_id_czstate

  for (weighted in c(FALSE, TRUE)) {
    for (full_window in c(TRUE, FALSE)) {
      for (ex_covid in c(FALSE, TRUE)) {
        cell_id <- paste0(
          cell$source, "_", cell$design, "_",
          ifelse(weighted, "wtd", "unwtd"), "_",
          ifelse(full_window, "full", "vary"), "_",
          ifelse(ex_covid, "exCOVID", "allYrs")
        )
        cat("Running cell:", cell_id, "...\n")

        res <- run_lpdid_cell(df, cell, weighted, full_window, ex_covid)

        if (nrow(res$results) > 0) {
          res$results$cell_id    <- cell_id
          res$results$source     <- cell$source
          res$results$design     <- cell$design
          res$results$weighted   <- weighted
          res$results$full_window <- full_window
          res$results$ex_covid   <- ex_covid
          grid_results[[cell_id]] <- res$results
          cat("  Horizons computed:", nrow(res$results), "\n")
        }
        if (nrow(res$weight_decomp) > 0) {
          res$weight_decomp$cell_id <- cell_id
          weight_decomps[[cell_id]] <- res$weight_decomp
        }
      }
    }
  }
}

# ============================================================
# Compile results
# ============================================================
all_results <- bind_rows(grid_results)
all_weights <- bind_rows(weight_decomps)

write.csv(all_results, file.path(OUT, "grid_results.csv"), row.names=FALSE)
write.csv(all_weights, file.path(OUT, "weight_decompositions.csv"), row.names=FALSE)
cat("Saved grid_results.csv:", nrow(all_results), "rows\n")
cat("Saved weight_decompositions.csv:", nrow(all_weights), "rows\n")

# ============================================================
# C3: Real per-horizon weight profiles
# horizon_share = n_events_at_h / sum(n_events over h) for each cell
# Note: pooled_coef is simple mean, NOT DRBS pooled LP-DiD (which weights by obs shares)
# ============================================================
if (nrow(all_weights) > 0) {
  weight_profiles <- all_weights %>%
    group_by(cell_id, h) %>%
    summarise(n_events_total = sum(n_events, na.rm=TRUE), .groups="drop") %>%
    group_by(cell_id) %>%
    mutate(horizon_share = n_events_total / sum(n_events_total, na.rm=TRUE),
           estimator_note = "simple_mean_over_h (NOT DRBS pooled LP-DiD which weights by obs shares)") %>%
    ungroup()
  write.csv(weight_profiles, file.path(OUT, "weight_profiles_per_cell.csv"), row.names=FALSE)
  cat("C3: Saved weight_profiles_per_cell.csv:", nrow(weight_profiles), "rows\n")
}

# ============================================================
# C4: Employment-rate outcome grid (lepop75 instead of lemp75)
# log employment rate = lepop75 = log(emp75/pop)
# Uses same event datasets (lepop75_dif[N] already computed)
# SEER-2022-hold rule: pop from SEER capped at 2022 for 2023+
# ============================================================
cat("=== C4: Employment-rate outcome (lepop75_dif) ===\n")

run_lpdid_rate_cell <- function(df, cell, weighted, full_window, ex_covid) {
  if (ex_covid) df <- df %>% filter(!year %in% c(2020, 2021))
  if (full_window) {
    df_use <- df %>% filter(!is.na(lepop75_dif9))
  } else {
    df_use <- df
  }
  wt_col <- if (weighted) "pop" else NULL
  h_seq <- 0:8
  results <- list()
  for (h in h_seq) {
    dif_num <- h + 4
    y_var <- paste0("lepop75_dif", dif_num)
    x_var <- paste0("lmw_dif",    dif_num)
    if (!y_var %in% names(df_use) || !x_var %in% names(df_use)) next
    if (sum(!is.na(df_use[[y_var]])) < 50) next
    df_h <- df_use %>% filter(!is.na(.data[[y_var]]), !is.na(.data[[x_var]]),
                               !is.na(pair_id_num), !is.na(year))
    if (nrow(df_h) < 100) next
    formula_str <- paste0(y_var, " ~ ", x_var, " | pair_id_num^year")
    tryCatch({
      if (!is.null(wt_col) && wt_col %in% names(df_h)) {
        wts <- df_h[[wt_col]]; wts[is.na(wts)|wts<=0] <- 1
        fit <- feols(as.formula(formula_str), data=df_h, weights=wts, cluster=~statefips, warn=FALSE, notes=FALSE)
      } else {
        fit <- feols(as.formula(formula_str), data=df_h, cluster=~statefips, warn=FALSE, notes=FALSE)
      }
      coef_val <- coef(fit)[x_var]
      se_val   <- se(fit, cluster=~statefips)[x_var]
      n_obs    <- nobs(fit)
      n_clust  <- length(unique(df_h$statefips[!is.na(df_h$statefips)]))
      results[[length(results)+1]] <- data.frame(
        h=h, coef=coef_val, se=se_val,
        ci95_lo=coef_val - 1.96*se_val,
        ci95_hi=coef_val + 1.96*se_val,
        n_obs=n_obs, n_clusters=n_clust,
        stringsAsFactors=FALSE
      )
    }, error=function(e) cat("  Rate h=", h, ": error:", conditionMessage(e), "\n"))
  }
  if (length(results)>0) bind_rows(results) else data.frame()
}

rate_grid_results <- list()
for (cell in cells) {
  df <- get(cell$df_name)
  df$pair_id_county <- if ("pair_id_county" %in% names(df)) df$pair_id_county else df$pair_id_czstate
  if (!"lepop75_dif4" %in% names(df)) { cat("lepop75_dif4 missing for", cell$df_name, "\n"); next }
  for (weighted in c(FALSE, TRUE)) {
    for (full_window in c(TRUE, FALSE)) {
      for (ex_covid in c(FALSE, TRUE)) {
        cell_id <- paste0("rate_", cell$source, "_", cell$design, "_",
                          ifelse(weighted,"wtd","unwtd"), "_",
                          ifelse(full_window,"full","vary"), "_",
                          ifelse(ex_covid,"exCOVID","allYrs"))
        res <- run_lpdid_rate_cell(df, cell, weighted, full_window, ex_covid)
        if (nrow(res) > 0) {
          res$cell_id <- cell_id; res$source <- cell$source
          res$design <- cell$design; res$weighted <- weighted
          res$full_window <- full_window; res$ex_covid <- ex_covid
          res$outcome <- "log_emp_rate"
          rate_grid_results[[cell_id]] <- res
          cat(" ", cell_id, "horizons:", nrow(res), "\n")
        }
      }
    }
  }
}
if (length(rate_grid_results) > 0) {
  rate_all <- bind_rows(rate_grid_results)
  write.csv(rate_all, file.path(OUT, "grid_results_emprate.csv"), row.names=FALSE)
  rate_coef_dir <- file.path(OUT, "per_cell_coefs_emprate")
  dir.create(rate_coef_dir, showWarnings=FALSE)
  for (cid in unique(rate_all$cell_id)) {
    write.csv(rate_all %>% filter(cell_id==cid),
              file.path(rate_coef_dir, paste0(cid, ".csv")), row.names=FALSE)
  }
  cat("Saved grid_results_emprate.csv:", nrow(rate_all), "rows\n")
} else {
  cat("No employment-rate results (lepop75_dif vars not available)\n")
}

# ============================================================
# Per-cell coefficient CSV (one per cell)
# ============================================================
coef_dir <- file.path(OUT, "per_cell_coefs")
dir.create(coef_dir, showWarnings=FALSE)
for (cid in unique(all_results$cell_id)) {
  sub <- all_results %>% filter(cell_id==cid)
  write.csv(sub, file.path(coef_dir, paste0(cid, ".csv")), row.names=FALSE)
}
cat("Per-cell coefficient CSVs written to", coef_dir, "\n")

# ============================================================
# Figures for 4 headline cells
# ============================================================
# Headline cells: CBP-2023 BCP unweighted full allYrs
#                 CBP-2023 MSCZ unweighted full allYrs
#                 QCEW-2025 BCP unweighted full allYrs
#                 QCEW-2025 MSCZ unweighted full allYrs
headline_cells <- c(
  "cbp_bcp_unwtd_full_allYrs",
  "cbp_mscz_unwtd_full_allYrs",
  "qcew_bcp_unwtd_full_allYrs",
  "qcew_mscz_unwtd_full_allYrs"
)

for (cid in headline_cells) {
  df_fig <- all_results %>% filter(cell_id==cid)
  if (nrow(df_fig) == 0) {
    cat("No results for headline cell:", cid, "\n")
    next
  }

  # Map h to relative event-time labels:
  # dif1=pre-3, dif2=pre-2, dif3=0 (ref), dif4=h0, ..., dif9=h5
  # For the event study plot, we show pre-trends and post horizons
  # Using DRBS convention: horizontal axis = horizon relative to event

  p <- ggplot(df_fig, aes(x=h)) +
    geom_hline(yintercept=0, linetype="dashed", color="gray50") +
    geom_ribbon(aes(ymin=ci95_lo, ymax=ci95_hi), alpha=0.2, fill="steelblue") +
    geom_line(aes(y=coef), color="steelblue", linewidth=1) +
    geom_point(aes(y=coef), color="steelblue", size=2) +
    geom_errorbar(aes(ymin=ci95_lo, ymax=ci95_hi), width=0.2, color="steelblue") +
    scale_x_continuous(breaks=0:8, labels=0:8) +
    labs(
      title=paste("LP-DiD event study:", gsub("_", " ", cid)),
      x="Years after MW increase (h)",
      y="log(employment) change relative to t-1"
    ) +
    theme_bw(base_size=12) +
    theme(panel.grid.minor=element_blank())

  ggsave(file.path(FIG, paste0("fig_lpdid_", cid, ".pdf")), p,
         width=8, height=5)
  cat("Figure saved:", cid, "\n")
}

# ============================================================
# Summary table: pooled h=0..8 effect for each cell
# Note: pooled_coef is a simple mean over supported horizons (different from DRBS pooled LP-DiD)
# C9 fix: se_at_h0/se_at_h5 were mislabeled; they hold coefficients, renamed to coef_at_h0/coef_at_hmax
# ============================================================
pooled <- all_results %>%
  group_by(cell_id, source, design, weighted, full_window, ex_covid) %>%
  summarise(
    h_range = paste0(min(h), "-", max(h)),
    n_horizons = n(),
    pooled_coef_simple_mean = mean(coef, na.rm=TRUE),
    coef_at_h0 = coef[h==0][1],
    coef_at_hmax = coef[h==max(h)][1],
    h_max_computed = max(h),
    .groups="drop"
  )

write.csv(pooled, file.path(OUT, "grid_pooled_summary.csv"), row.names=FALSE)
cat("Saved grid_pooled_summary.csv:", nrow(pooled), "cells\n")

# h=6-8 specific results
h68_results <- all_results %>% filter(h >= 6)
if (nrow(h68_results) > 0) {
  write.csv(h68_results, file.path(OUT, "grid_results_h68.csv"), row.names=FALSE)
  cat("Saved grid_results_h68.csv:", nrow(h68_results), "rows\n")
} else {
  cat("No h=6-8 results computed (insufficient events).\n")
}

# h=0-8 pooled summary with horizon weights
pooled_h08 <- all_results %>%
  group_by(cell_id, source, design, weighted, full_window, ex_covid) %>%
  summarise(
    h_min = min(h),
    h_max = max(h),
    h_range = paste0(min(h), "-", max(h)),
    n_horizons = n(),
    pooled_coef_h0max = mean(coef, na.rm=TRUE),
    coef_at_h0 = coef[h==0][1],
    coef_at_hmax = coef[h==max(h)][1],
    weight_method = "simple_mean_over_supported_horizons",
    .groups="drop"
  )
write.csv(pooled_h08, file.path(OUT, "grid_pooled_summary_h08.csv"), row.names=FALSE)
cat("Saved grid_pooled_summary_h08.csv\n")

cat("\n=== DONE: 06_lpdid_grid_h8.R ===\n")
