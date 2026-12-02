#!/usr/bin/env Rscript -I
# Item 2: Splice-seam test
# From 006's triple_overlap_matched.csv:
# (a) Compute each county's imputed-vs-published gap (2014-16 mean)
# (b) Test whether gap differs within border pairs by treatment side
#     NOTE: triple_overlap and events files only contain high-wage-side county
#     (wagerank90=1 for all rows). True within-pair test requires both sides.
#     Available test: does gap correlate with event_combined=1 vs clean_control status?
# (c) Re-estimate CBP border cells with published segment rescaled by county's gap

suppressPackageStartupMessages({
  library(fixest); library(dplyr); library(tidyr)
})

OUT006 <- "/workspace/eval/followup/006-002-gate-conformance/results"
OUT007 <- "/workspace/eval/followup/007-002b-residuals/results"
OUT    <- "/workspace/eval/followup/009-003-referee/results"
dir.create(OUT, showWarnings=FALSE, recursive=TRUE)

# ============================================================
# Load triple overlap data
# ============================================================
cat("Loading triple_overlap_matched.csv...\n")
tri <- read.csv(file.path(OUT006, "triple_overlap_matched.csv"), stringsAsFactors=FALSE)
cat("Rows:", nrow(tri), "\n")
cat("Years:", sort(unique(tri$year)), "\n")

# 2014-16 overlap with both series available
tri_overlap <- tri %>%
  filter(year %in% c(2014, 2015, 2016)) %>%
  mutate(
    lemp75     = suppressWarnings(as.numeric(lemp75)),
    lemp75_pub = suppressWarnings(as.numeric(lemp75_pub))
  ) %>%
  filter(!is.na(lemp75) & !is.na(lemp75_pub)) %>%
  mutate(gap = lemp75 - lemp75_pub)

cat("Overlap rows (2014-16, non-NA):", nrow(tri_overlap), "\n")

# Summary stats
cat("Mean gap (imputed - published):", round(mean(tri_overlap$gap, na.rm=TRUE), 4), "\n")
cat("Median gap:", round(median(tri_overlap$gap, na.rm=TRUE), 4), "\n")
cat("SD gap:", round(sd(tri_overlap$gap, na.rm=TRUE), 4), "\n")

# ============================================================
# (a) County-level mean gap 2014-16
# ============================================================
county_gap <- tri_overlap %>%
  group_by(county, statefips) %>%
  summarise(
    gap_mean_1416 = mean(gap, na.rm=TRUE),
    gap_sd_1416   = sd(gap, na.rm=TRUE),
    n_years_obs   = sum(!is.na(gap)),
    countypair_ids = paste(unique(countypair_id), collapse="|"),
    .groups="drop"
  ) %>%
  mutate(county = as.integer(county))

cat("Counties with gap computed:", nrow(county_gap), "\n")
cat("Mean county gap:", round(mean(county_gap$gap_mean_1416, na.rm=TRUE), 4), "\n")

write.csv(county_gap, file.path(OUT, "splice_gap_withinpair.csv"), row.names=FALSE)
cat("Saved splice_gap_withinpair.csv\n")

# ============================================================
# (b) Gap test: within-pair treatment-side comparison
# STRUCTURAL LIMITATION: triple_overlap and events files only contain
# high-wage-side counties (wagerank90=1 for all rows in events file).
# True within-pair test (gap for high-MW county vs low-MW county in same pair)
# cannot be performed with available data.
#
# AVAILABLE TEST: Does gap differ between counties that had events
# (event_combined=1) vs counties that served as controls (clean_control=1)?
# ============================================================
cat("\n=== Gap test (available data) ===\n")
cat("NOTE: All counties in events/overlap file are high-wage-side (wagerank90=1).\n")
cat("True within-pair test requires low-wage county data not staged here.\n")
cat("Running available test: event_combined=1 vs clean_control=1 gap comparison.\n\n")

# Load CBP BCP events to get event status per county
cbp_bcp <- read.csv(file.path(OUT007, "events_cbp_bcp_2023.csv"), stringsAsFactors=FALSE)
cbp_bcp$county <- as.integer(cbp_bcp$county)

# For each county, identify if it was ever event_combined=1 (treated) in any cohort
county_event_status <- cbp_bcp %>%
  group_by(county) %>%
  summarise(
    ever_treated     = any(event_combined == 1, na.rm=TRUE),
    n_treated_cohorts = sum(event_combined == 1, na.rm=TRUE),
    ever_control      = any(clean_control == 1, na.rm=TRUE),
    n_control_cohorts = sum(clean_control == 1, na.rm=TRUE),
    n_total_obs       = n(),
    .groups="drop"
  ) %>%
  mutate(county_role = case_when(
    ever_treated ~ "treated_at_some_cohort",
    ever_control ~ "control_only",
    TRUE         ~ "other"
  ))

# Merge gap into event status
gap_with_status <- county_gap %>%
  left_join(county_event_status, by="county")

cat("County gap × event status:\n")
gap_summary <- gap_with_status %>%
  group_by(county_role) %>%
  summarise(
    n_counties = n(),
    mean_gap   = mean(gap_mean_1416, na.rm=TRUE),
    sd_gap     = sd(gap_mean_1416, na.rm=TRUE),
    .groups="drop"
  )
print(gap_summary, digits=4)

# T-test: do treated counties differ from control counties in gap?
treated_gaps <- gap_with_status %>% filter(county_role == "treated_at_some_cohort") %>%
  pull(gap_mean_1416)
control_gaps <- gap_with_status %>% filter(county_role == "control_only") %>%
  pull(gap_mean_1416)

cat(sprintf("\nTreated counties: n=%d, mean gap=%.4f\n",
            length(treated_gaps[!is.na(treated_gaps)]),
            mean(treated_gaps, na.rm=TRUE)))
cat(sprintf("Control counties: n=%d, mean gap=%.4f\n",
            length(control_gaps[!is.na(control_gaps)]),
            mean(control_gaps, na.rm=TRUE)))

if (length(treated_gaps[!is.na(treated_gaps)]) > 1 &&
    length(control_gaps[!is.na(control_gaps)]) > 1) {
  t_res <- t.test(treated_gaps, control_gaps, var.equal=FALSE)
  cat(sprintf("Two-sample t-test: diff=%.4f, t=%.3f, p=%.4f\n",
              mean(treated_gaps, na.rm=TRUE) - mean(control_gaps, na.rm=TRUE),
              t_res$statistic, t_res$p.value))
  t_verdict <- if (t_res$p.value < 0.05) {
    "SIGNIFICANT (p<0.05): gap differs between treated and control counties"
  } else {
    "NOT SIGNIFICANT (p>=0.05): gap is similar across treated and control counties"
  }
  cat(t_verdict, "\n")
} else {
  t_res <- list(statistic=NA, p.value=NA)
  cat("Insufficient data for t-test\n")
  t_verdict <- "insufficient data"
}

# ============================================================
# (c) Re-estimate CBP border cells with rescaled published dif values
# ============================================================
cat("\n=== CBP BCP rescaled re-estimation ===\n")

# Merge gap into CBP events
cbp_bcp$county_int <- as.integer(cbp_bcp$county)
cbp_bcp_gap <- left_join(cbp_bcp, county_gap %>% dplyr::select(county, gap_mean_1416),
                          by=c("county_int"="county"))

n_matched   <- sum(!is.na(cbp_bcp_gap$gap_mean_1416))
n_missing   <- sum(is.na(cbp_bcp_gap$gap_mean_1416))
grand_mean  <- mean(county_gap$gap_mean_1416, na.rm=TRUE)
cat(sprintf("Matched gap for %d rows; %d missing (%.1f%%) → use grand mean %.4f\n",
            n_matched, n_missing, 100*n_missing/nrow(cbp_bcp_gap), grand_mean))

cbp_bcp_gap$gap_use <- ifelse(is.na(cbp_bcp_gap$gap_mean_1416),
                               grand_mean, cbp_bcp_gap$gap_mean_1416)

# Adjust dif variables that straddle the 2016/2017 splice
# For event year t: dif[h+4] = employment(t+h) - employment(t-1)
# If (t-1) <= 2016 AND (t+h) >= 2017:
#   raw dif embeds imputed baseline (high) vs published outcome (low)
#   = true dif - gap → corrected = raw dif + gap (less negative)
n_straddle_treated <- integer(9)
for (h in 0:8) {
  dif_num <- h + 4
  dif_col <- paste0("lemp75_dif", dif_num)
  if (!dif_col %in% names(cbp_bcp_gap)) next

  # Rows that straddle the splice
  straddles <- (cbp_bcp_gap$year - 1 <= 2016) & (cbp_bcp_gap$year + h >= 2017)
  n_straddle_treated[h+1] <- sum(straddles & cbp_bcp_gap$event_combined == 1, na.rm=TRUE)

  new_col <- paste0("lemp75_rescaled_dif", dif_num)
  cbp_bcp_gap[[new_col]] <- suppressWarnings(as.numeric(cbp_bcp_gap[[dif_col]]))
  cbp_bcp_gap[[new_col]][straddles] <-
    cbp_bcp_gap[[new_col]][straddles] + cbp_bcp_gap$gap_use[straddles]

  if (h >= 4) {
    n_st <- sum(straddles, na.rm=TRUE)
    pct_treated <- 100 * n_straddle_treated[h+1] /
      max(1, sum(cbp_bcp_gap$event_combined==1 &
                   !is.na(cbp_bcp_gap[[dif_col]]), na.rm=TRUE))
    cat(sprintf("  h=%d: %d straddling rows (%d treated, %.0f%% of treated event rows)\n",
                h, n_st, n_straddle_treated[h+1], pct_treated))
  }
}

# Run LP-DiD: original vs rescaled
run_lpdid_variant <- function(df, full_window, use_rescaled, label) {
  df_int <- df
  df_int$pair_id_num <- as.numeric(df_int$pair_id_num)
  df_int$year <- as.integer(df_int$year)
  df_int$statefips <- as.integer(df_int$statefips)

  if (full_window) df_int <- df_int %>% filter(!is.na(lemp75_dif9))

  results <- list()
  for (h in 0:8) {
    dif_num <- h + 4
    orig_col <- paste0("lemp75_dif", dif_num)
    resc_col <- paste0("lemp75_rescaled_dif", dif_num)
    x_var    <- paste0("lmw_dif", dif_num)

    y_var <- if (use_rescaled && resc_col %in% names(df_int)) resc_col else orig_col
    if (!y_var %in% names(df_int) || !x_var %in% names(df_int)) next

    df_h <- df_int %>%
      filter(!is.na(.data[[y_var]]), !is.na(.data[[x_var]]),
             !is.na(pair_id_num), !is.na(year))
    if (nrow(df_h) < 100) next

    tryCatch({
      fit <- feols(as.formula(paste0(y_var, " ~ ", x_var, " | pair_id_num^year")),
                   data=df_h, cluster=~statefips, warn=FALSE, notes=FALSE)
      coef_val <- coef(fit)[x_var]
      se_val   <- se(fit, cluster=~statefips)[x_var]
      results[[length(results)+1]] <- data.frame(
        h=h, coef=coef_val, se=se_val,
        ci95_lo=coef_val - 1.96*se_val,
        ci95_hi=coef_val + 1.96*se_val,
        n_obs=nobs(fit),
        n_clusters=length(unique(df_h$statefips[!is.na(df_h$statefips)])),
        variant=label,
        n_straddle=n_straddle_treated[h+1],
        stringsAsFactors=FALSE
      )
    }, error=function(e) cat(sprintf("  h=%d: %s\n", h, conditionMessage(e))))
  }
  if (length(results) > 0) bind_rows(results) else data.frame()
}

res_orig <- run_lpdid_variant(cbp_bcp_gap, TRUE, FALSE, "original")
res_resc <- run_lpdid_variant(cbp_bcp_gap, TRUE, TRUE,  "rescaled_gap")

rescaled_all <- bind_rows(res_orig, res_resc)
write.csv(rescaled_all, file.path(OUT, "splice_rescaled_cells.csv"), row.names=FALSE)
cat("\nSaved splice_rescaled_cells.csv:", nrow(rescaled_all), "rows\n")

cat("\nComparison at late horizons (original vs rescaled):\n")
comparison <- rescaled_all %>%
  dplyr::select(h, coef, se, variant) %>%
  pivot_wider(names_from=variant, values_from=c(coef, se)) %>%
  filter(h >= 4) %>%
  mutate(
    diff = coef_rescaled_gap - coef_original,
    rescaled_still_negative = coef_rescaled_gap < 0,
    rescaled_excludes_zero  = (coef_rescaled_gap - 1.96*se_rescaled_gap) > 0 |
                              (coef_rescaled_gap + 1.96*se_rescaled_gap) < 0
  )
print(comparison, digits=4)

cat(sprintf("\nMean gap used for correction: %.4f\n", grand_mean))
cat(sprintf("Gap test: treated=%.4f, control=%.4f, verdict: %s\n",
            mean(treated_gaps, na.rm=TRUE),
            mean(control_gaps, na.rm=TRUE),
            t_verdict))

cat("\n=== DONE: 02_splice_seam.R ===\n")
