#!/usr/bin/env Rscript
# Item 2c: Re-estimate CBP BCP cells with published segment rescaled by county gap
# Correction: for event cohort year g <= 2017, at horizon h where g+h >= 2017,
# the dif variable straddles the imputed/published splice.
# adjusted_dif = measured_dif - gap_i
# where gap_i = lemp75_pub - lemp75_imp (2014-16 mean, usually negative)
# gap_i is negative => adjusted_dif = measured_dif + |gap_i| (less negative)

suppressPackageStartupMessages({
  library(fixest); library(dplyr)
})

PREV    <- "/workspace/eval/followup/007-002b-residuals/results"
OUT009  <- "/workspace/eval/followup/008-003-referee-cont1/results"

# Load county gaps
county_gaps <- read.csv(file.path(OUT009, "splice_gap_county.csv"), stringsAsFactors=FALSE)
cross_mean_gap <- mean(county_gaps$gap_mean, na.rm=TRUE)
cat(sprintf("Cross-county mean gap (fallback): %.4f\n", cross_mean_gap))

gap_map <- setNames(county_gaps$gap_mean, as.character(county_gaps$county))

# Function to adjust dif variables for splice
adjust_dif_for_splice <- function(df) {
  # Map county gap
  df$splice_gap <- gap_map[as.character(df$county)]
  df$splice_gap[is.na(df$splice_gap)] <- cross_mean_gap
  df$splice_gap_source <- ifelse(is.na(gap_map[as.character(df$county)]),
                                  "cross_mean", "own_gap")

  # For each dif variable (h=0..12), apply correction when:
  # event cohort year g <= 2017 AND g + h >= 2017
  # dif[h+4]: h=0..8 → dif4..dif12
  # Condition: year <= 2017 AND (year + h) >= 2017 i.e. h >= 2017 - year

  for (h in 0:12) {
    dif_var <- paste0("lemp75_dif", h + 4)
    if (!dif_var %in% names(df)) next

    # Correction rows: year <= 2017 AND year + h >= 2017
    needs_correction <- df$year <= 2017 & (df$year + h) >= 2017

    df[[dif_var]] <- ifelse(needs_correction,
                            df[[dif_var]] - df$splice_gap,
                            df[[dif_var]])
  }
  df
}

# ============================================================
# Load CBP BCP events and apply correction
# ============================================================
cat("Loading CBP BCP events...\n")
cbp_bcp <- read.csv(file.path(PREV, "events_cbp_bcp_2023.csv"), stringsAsFactors=FALSE)
cbp_bcp$year       <- as.integer(cbp_bcp$year)
cbp_bcp$statefips  <- as.integer(cbp_bcp$statefips)
cbp_bcp$pair_id_num <- as.numeric(cbp_bcp$pair_id_num)

cat("Rows:", nrow(cbp_bcp), "\n")
cat("Event cohort years affected by splice (2010-2017):",
    sort(unique(cbp_bcp$year[cbp_bcp$year >= 2010 & cbp_bcp$year <= 2017])), "\n")

# Apply correction
cat("Applying splice correction...\n")
cbp_bcp_adj <- adjust_dif_for_splice(cbp_bcp)

# Check correction applied
n_own_gap <- sum(cbp_bcp_adj$year <= 2017 & (cbp_bcp_adj$year + 5) >= 2017 &
                 cbp_bcp_adj$splice_gap_source == "own_gap", na.rm=TRUE)
n_cross   <- sum(cbp_bcp_adj$year <= 2017 & (cbp_bcp_adj$year + 5) >= 2017 &
                 cbp_bcp_adj$splice_gap_source == "cross_mean", na.rm=TRUE)
cat(sprintf("At h=5: %d rows with own gap, %d rows with cross-mean gap\n", n_own_gap, n_cross))

# ============================================================
# Run LP-DiD: BCP unwtd full, allYrs variant, rescaled
# Compare to original (from pandemic_exclusion_grid.csv)
# ============================================================
run_rescaled_cell <- function(df, variant="allYrs", full_window=TRUE) {
  if (full_window) df_use <- df %>% filter(!is.na(lemp75_dif9)) else df_use <- df

  h_seq <- 0:8
  results <- list()

  for (h in h_seq) {
    dif_num <- h + 4L
    y_var   <- paste0("lemp75_dif", dif_num)
    x_var   <- paste0("lmw_dif",    dif_num)
    if (!y_var %in% names(df_use) || !x_var %in% names(df_use)) next

    df_h <- df_use %>%
      filter(!is.na(.data[[y_var]]), !is.na(.data[[x_var]]),
             !is.na(pair_id_num), !is.na(year))
    if (nrow(df_h) < 100) next

    formula_str <- paste0(y_var, " ~ ", x_var, " | pair_id_num^year")
    tryCatch({
      fit <- feols(as.formula(formula_str), data=df_h,
                   cluster=~statefips, warn=FALSE, notes=FALSE)
      coef_val <- coef(fit)[x_var]
      se_val   <- se(fit, cluster=~statefips)[x_var]
      results[[length(results)+1]] <- data.frame(
        h=h, variant=variant,
        coef=coef_val, se=se_val,
        ci95_lo=coef_val - 1.96*se_val,
        ci95_hi=coef_val + 1.96*se_val,
        n_obs=nobs(fit),
        stringsAsFactors=FALSE
      )
    }, error=function(e) cat("  h=", h, "error:", conditionMessage(e), "\n"))
  }
  if (length(results) > 0) bind_rows(results) else data.frame()
}

cat("Running original (unrescaled) CBP BCP unwtd full...\n")
orig_res <- run_rescaled_cell(cbp_bcp, variant="original_unrescaled")

cat("Running rescaled CBP BCP unwtd full...\n")
adj_res  <- run_rescaled_cell(cbp_bcp_adj, variant="splice_rescaled")

# Compare
both <- bind_rows(orig_res, adj_res)
write.csv(both, file.path(OUT009, "splice_rescaled_cells.csv"), row.names=FALSE)
cat("Saved splice_rescaled_cells.csv\n")

# Print comparison
cat("\nComparison at late horizons (h=4-8):\n")
comp <- both %>%
  filter(h >= 0) %>%
  select(h, variant, coef, se) %>%
  tidyr::pivot_wider(names_from=variant, values_from=c(coef, se))
print(comp)

# Summary: difference between original and rescaled
diff_tbl <- orig_res %>%
  left_join(adj_res %>% select(h, coef, se) %>% rename(coef_adj=coef, se_adj=se), by="h") %>%
  mutate(delta=coef_adj - coef) %>%
  select(h, coef, coef_adj, delta)
cat("\nDelta (rescaled - original):\n")
print(diff_tbl)

cat("\n=== DONE: 02c_splice_rescaled.R ===\n")
