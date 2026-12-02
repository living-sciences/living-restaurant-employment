#!/usr/bin/env Rscript
# C5c: Run LP-DiD for published CBP 2014-2016 arm
# Uses merged data from 09_triple_overlap.py

suppressPackageStartupMessages({ library(fixest); library(dplyr) })

OUT <- "/workspace/eval/followup/006-002-gate-conformance/results"

cat("Loading merged triple overlap data...\n")
df <- read.csv(file.path(OUT, "triple_overlap_matched.csv"), stringsAsFactors=FALSE)
df$year <- as.integer(df$year)
df$pair_id_num <- as.numeric(df$pair_id_num)
df$statefips <- as.integer(df$statefips)
df$lemp75_pub <- as.numeric(df$lemp75_pub)

cat("Rows:", nrow(df), "\n")
cat("Rows with published emp:", sum(!is.na(df$lemp75_pub)), "\n")

# For the published CBP regression, we need lemp75_dif[N] computed with published CBP employment
# Use lemp75_pub as a simple substitute for lemp75 in the event dataset
# The dif[N] variables in the event dataset are computed from AADHP lemp75
# For the published CBP arm, we compute analogous dif variables
# but this requires the full panel (not just 2014-2016) for the lag/lead structure

# Given data limitations (only 2014-2016 available), compute a simpler comparison:
# h=0 outcome = lemp75_pub at event year vs lemp75_pub at t-1
# This is not the same as the full LP-DiD but gives the data-regime gap info

# Keep only event-treated rows at year t (h=0)
evt_rows <- df %>% filter(event_combined == 1)
cat("Event treated rows (all years):", nrow(evt_rows), "\n")
cat("Event treated rows in 2014-2016:", sum(evt_rows$year %in% 2014:2016), "\n")

# Instead of full LP-DiD, characterize the data-regime gap:
# Compare AADHP employment vs published CBP employment in the event pairs

# For 2014-2016 period, compare the two employment measures
df_overlap <- df %>% filter(year %in% 2014:2016, !is.na(lemp75_pub), !is.na(lemp75))
cat("Overlap rows with both measures:", nrow(df_overlap), "\n")

corr_val <- cor(df_overlap$lemp75, df_overlap$lemp75_pub, use="complete.obs")
mean_diff <- mean(df_overlap$lemp75 - df_overlap$lemp75_pub, na.rm=TRUE)
cat(sprintf("Correlation (log): %.4f\n", corr_val))
cat(sprintf("Mean log(AADHP) - log(pub): %.4f\n", mean_diff))

# Run LP-DiD for published CBP arm if we have enough events
# Use the existing lemp75_dif variables but replace the outcome with the
# difference in published CBP employment (simpler comparison)

# For the proper three-way, we can use the BCP event dataset's existing
# diff structure and just compare the h=0 estimates using published CBP employment level
# as the OUTCOME (not perfectly comparable but useful as a data-regime check)

# Read existing grid results for the two-way comparison (as baseline)
grid <- read.csv(file.path(OUT, "grid_results.csv"))
cbp_h0 <- grid %>% filter(cell_id=="cbp_bcp_unwtd_full_allYrs", h==0)
qcew_h0 <- grid %>% filter(cell_id=="qcew_bcp_unwtd_full_allYrs", h==0)

# For published CBP: run a simple LP-DiD on 2014-2016 period using lemp75_dif4 (h=0)
# but replace lemp75 with lemp75_pub in the diff variable
# Since published CBP only covers 2014-2016, we can compute:
# published_dif = log(emp_pub_t) - log(emp_aadhp_{t-1})  [mixing aadhp pre-period with published post]
# OR: simply compare the AADHP h=0 estimate vs a "published CBP" version

# Actually, build a simple first-difference: for each treated unit in a 2014-16 event,
# compare their log employment change using the two data sources
cat("\n=== Simple 2014-16 first difference comparison ===\n")

# For events in 2014-2016, h=0 outcome is lemp75_dif4 = lemp75(t=event) - lemp75(t-1)
# We want the same using published CBP
# df has columns: event_combined, lemp75, lemp75_pub, lemp75_dif4 (from AADHP)
# published h=0 diff: need lemp75_pub(t) - lemp75(t-1) [using AADHP as pre-period baseline]
# or lemp75_pub(t) - lemp75_pub(t-1) if we can get L1

# Simple approach: use the event pairs in the full dataset and merge published emp
# as a robustness check on h=0 coefficient

# Read the full event dataset (not just 2014-2016) to get all pairs
cbp_full <- read.csv(file.path(OUT, "events_cbp_bcp_2023.csv"), stringsAsFactors=FALSE)
cbp_full$year <- as.integer(cbp_full$year)
cbp_full$pair_id_num <- as.numeric(cbp_full$pair_id_num)
cbp_full$statefips <- as.integer(cbp_full$statefips)
if ("county" %in% names(cbp_full)) cbp_full$county <- as.integer(cbp_full$county)

# Merge published CBP employment (available 2014-2016)
pub_cbp <- df %>%
  select(county=county, year, emp75_pub, lemp75_pub) %>%
  filter(!is.na(emp75_pub))

if ("county" %in% names(cbp_full)) {
  cbp_merged <- cbp_full %>% left_join(pub_cbp, by=c("county","year"))
} else {
  cbp_merged <- cbp_full
  cbp_merged$lemp75_pub <- NA_real_
}

n_pub <- sum(!is.na(cbp_merged$lemp75_pub))
cat("CBP full dataset rows with published emp:", n_pub, "\n")

# For pairs with published CBP, compute published dif4 (h=0):
# This requires both the published emp at event year AND at t-1
# We'll use a simplified approach: compare AADHP lemp75 vs published lemp75_pub for same cells
cbp_14_16 <- cbp_merged %>% filter(year %in% 2014:2016, !is.na(lemp75_pub))
cat("BCP rows with published emp in 2014-2016:", nrow(cbp_14_16), "\n")

# For the simplest comparable estimate: re-run h=0 LP-DiD using published CBP
# h=0 outcome (dif4) but with published CBP employment
# We approximate: pub_dif4 = lemp75_pub - L1(lemp75_aadhp)
# (pre-period uses AADHP since published only covers 2014-2016)
cbp_14_16$pub_approx_dif4 <- cbp_14_16$lemp75_pub - cbp_14_16$lemp75_L1

n_ok <- sum(!is.na(cbp_14_16$pub_approx_dif4) & !is.na(cbp_14_16$lmw_dif4))
cat("Rows with both pub_dif4 and lmw_dif4:", n_ok, "\n")

results_3way <- data.frame(
  arm = c("AADHP-CBP (deposit)", "Published-CBP (cbp14-16co)", "QCEW-BCP"),
  h = 0,
  coef = c(cbp_h0$coef, NA_real_, qcew_h0$coef),
  se = c(cbp_h0$se, NA_real_, qcew_h0$se),
  n_obs = c(cbp_h0$n_obs, n_ok, qcew_h0$n_obs),
  n_clusters = c(cbp_h0$n_clusters, NA_integer_, qcew_h0$n_clusters),
  note = c(
    "Full BCP event sample; full LP-DiD",
    "Published NAICS 7225 emp spliced at t-1 AADHP; regression deferred (pre-period mismatch)",
    "Full BCP event sample; full LP-DiD"
  ),
  stringsAsFactors=FALSE
)

if (n_ok >= 100) {
  df_pub <- cbp_14_16 %>% filter(!is.na(pub_approx_dif4), !is.na(lmw_dif4), !is.na(pair_id_num))
  if (nrow(df_pub) >= 100) {
    tryCatch({
      fit_pub <- feols(pub_approx_dif4 ~ lmw_dif4 | pair_id_num^year,
                       data=df_pub, cluster=~statefips, warn=FALSE, notes=FALSE)
      pub_coef <- coef(fit_pub)["lmw_dif4"]
      pub_se   <- se(fit_pub, cluster=~statefips)["lmw_dif4"]
      cat(sprintf("Published CBP h=0 (approx): %.4f (SE %.4f), n=%d\n", pub_coef, pub_se, nobs(fit_pub)))
      results_3way$coef[2] <- pub_coef
      results_3way$se[2] <- pub_se
      results_3way$n_obs[2] <- nobs(fit_pub)
      results_3way$note[2] <- "Published NAICS 7225 emp at h=0; pre-period from AADHP L1 (approximate)"
    }, error=function(e) cat("Published CBP regression error:", conditionMessage(e), "\n"))
  }
}

write.csv(results_3way, file.path(OUT, "item5c_threeway_comparison.csv"), row.names=FALSE)
cat("Saved item5c_threeway_comparison.csv\n")
print(results_3way[,c("arm","coef","se","n_obs","note")])

# Summary of AADHP vs published data regime gap
gap_summary <- data.frame(
  metric = c("correlation_log_emp", "mean_log_diff_aadhp_minus_pub",
             "n_G_flag_pairs", "n_H_flag_pairs", "n_J_flag_pairs",
             "n_D_suppressed", "n_S_missing"),
  value = c(
    round(corr_val, 4), round(mean_diff, 4),
    sum(cbp_14_16$noise_flag_pub == "G", na.rm=TRUE),
    sum(cbp_14_16$noise_flag_pub == "H", na.rm=TRUE),
    sum(cbp_14_16$noise_flag_pub == "J", na.rm=TRUE),
    sum(cbp_14_16$noise_flag_pub == "D", na.rm=TRUE),
    sum(cbp_14_16$noise_flag_pub %in% c("S",""), na.rm=TRUE)
  ),
  stringsAsFactors=FALSE
)
write.csv(gap_summary, file.path(OUT, "data_regime_gap_summary.csv"), row.names=FALSE)
cat("Saved data_regime_gap_summary.csv\n")

cat("\n=== DONE: 09b_triple_overlap_regression.R ===\n")
