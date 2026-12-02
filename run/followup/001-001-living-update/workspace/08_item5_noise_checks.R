#!/usr/bin/env Rscript -I
# Item 5: Noise-regime checks
# 5a: J-flag exclusion robustness (CBP 2017-2023)
# 5b: 2014-2016 triple-overlap comparison (CBP vs QCEW vs both)

suppressPackageStartupMessages({
  library(fixest); library(dplyr)
})

WS  <- "/workspace/eval/followup/001-001-living-update"
OUT <- file.path(WS, "results")
DATA <- file.path(WS, "workspace/data")

cat("Loading data...\n")
cbp_bcp <- read.csv(file.path(OUT, "events_cbp_bcp_2023.csv"), stringsAsFactors=FALSE)
cbp_bcp$year <- as.integer(cbp_bcp$year)
cbp_bcp$statefips <- as.integer(cbp_bcp$statefips)
cbp_bcp$pair_id_num <- as.numeric(cbp_bcp$pair_id_num)

# Load CBP raw panel with noise flags
cbp_panel <- read.csv(file.path(DATA, "cbp_county_restaurant_1990_2023.csv"), stringsAsFactors=FALSE)
cbp_panel$county_fips <- as.integer(cbp_panel$county_fips)
cbp_panel$year <- as.integer(cbp_panel$year)
cat("CBP BCP event set:", nrow(cbp_bcp), "rows\n")
cat("CBP panel:", nrow(cbp_panel), "rows, flags:", table(cbp_panel$noise_flag[cbp_panel$year >= 2017]), "\n")

# ============================================================
# 5a: J-flag exclusion robustness
# ============================================================
cat("\n=== 5a: J-flag exclusion ===\n")
# J flag = employment range 100-249 (less precise noise infusion)
# Merge noise flags into event dataset via county
# (The event dataset has county-pair level; we need county-level flags)

# Get county FIPS from event dataset
# CBP BCP event data has 'county' column
# The event data has 'county' and 'noise_flag' (from the extended sample noise_flag column)
# noise_flag in event data was propagated from cbp_bcp_extended CSV
cbp_bcp$county <- as.integer(cbp_bcp$county)
cbp_bcp$year   <- as.integer(cbp_bcp$year)

# If noise_flag already in event data (from extension), use it directly
if ("noise_flag" %in% names(cbp_bcp) && any(!is.na(cbp_bcp$noise_flag[cbp_bcp$year >= 2017]))) {
  cbp_bcp_flags <- cbp_bcp
  cat("noise_flag already in event data\n")
} else if ("county" %in% names(cbp_bcp)) {
  # Merge from raw panel
  flag_lkp <- cbp_panel %>%
    filter(year >= 2017) %>%
    select(county_fips, year, noise_flag) %>%
    rename(county=county_fips)
  cbp_bcp_flags <- cbp_bcp %>% left_join(flag_lkp, by=c("county","year"),
                                           suffix=c("","_from_panel"))
  if ("noise_flag_from_panel" %in% names(cbp_bcp_flags)) {
    cbp_bcp_flags$noise_flag <- ifelse(is.na(cbp_bcp_flags$noise_flag),
                                        cbp_bcp_flags$noise_flag_from_panel,
                                        cbp_bcp_flags$noise_flag)
  }
  cat("noise_flag merged from CBP panel\n")
} else {
  cat("Note: 'county' column not in cbp_bcp event data\n")
  cbp_bcp_flags <- cbp_bcp
  cbp_bcp_flags$noise_flag <- NA_character_
}
cat("noise_flag col present:", "noise_flag" %in% names(cbp_bcp_flags), "\n")
cat("Flags in 2017+ data:\n")
print(table(cbp_bcp_flags$noise_flag[cbp_bcp_flags$year >= 2017], useNA="ifany"))

run_lpdid_simple <- function(df, label, h=0) {
  dif_num <- h + 4
  y_var <- paste0("lemp75_dif", dif_num)
  x_var <- paste0("lmw_dif",    dif_num)
  df <- df %>% filter(!is.na(.data[[y_var]]), !is.na(.data[[x_var]]),
                       !is.na(pair_id_num), !is.na(year))
  if (nrow(df) < 50) return(data.frame(label=label, h=h, beta=NA, se=NA, n=NA))
  tryCatch({
    fit <- feols(as.formula(paste0(y_var, " ~ ", x_var, " | pair_id_num^year")),
                 data=df, cluster=~statefips, warn=FALSE, notes=FALSE)
    beta <- coef(fit)[x_var]
    se_v <- se(fit, cluster=~statefips)[x_var]
    data.frame(label=label, h=h, beta=beta, se=se_v, n=nobs(fit),
               ci95_lo=beta-1.96*se_v, ci95_hi=beta+1.96*se_v)
  }, error=function(e) data.frame(label=label, h=h, beta=NA, se=NA, n=NA,
                                   ci95_lo=NA, ci95_hi=NA))
}

# Full sample
res_full <- bind_rows(lapply(0:5, function(h)
  run_lpdid_simple(cbp_bcp, "CBP_all_flags", h)))

# J-flag excluded: drop county-years where noise_flag=="J" for 2017+ period
# Since we don't have per-county flags merged properly at pair level,
# mark pairs where EITHER county has J flag in a 2017+ year
# Exclude pair-year obs where either county has J flag in 2017+
n_j_obs <- sum(cbp_bcp_flags$noise_flag=="J" & cbp_bcp_flags$year >= 2017, na.rm=TRUE)
cat("Obs with J flag (2017+):", n_j_obs, "\n")

if (n_j_obs > 0) {
  # Drop the J-flagged county row from the pair
  cbp_no_j <- cbp_bcp_flags %>%
    filter(!(noise_flag=="J" & year >= 2017))

  # After dropping, re-enforce pair completeness (need 2 obs per pair-year)
  cbp_no_j <- cbp_no_j %>%
    group_by(pair_id_num, year) %>%
    mutate(comp=n()) %>% ungroup() %>%
    filter(comp==2) %>% select(-comp)

  cat("CBP no-J rows:", nrow(cbp_no_j), "(vs", nrow(cbp_bcp), "full)\n")
  res_no_j <- bind_rows(lapply(0:5, function(h)
    run_lpdid_simple(cbp_no_j, "CBP_excl_J", h)))
} else {
  cat("No J-flag obs found; J-flag exclusion has no effect\n")
  j_counties <- cbp_panel %>%
    filter(noise_flag=="J", year >= 2017) %>%
    pull(county_fips) %>% unique()
  cat("  (J-flagged counties from raw panel:", length(j_counties), "but not in event data)\n")
  res_no_j <- bind_rows(lapply(0:5, function(h) {
    r <- run_lpdid_simple(cbp_bcp, "CBP_excl_J_sameAsFull", h)
    r$note <- "J-flag not in event data pair column; result equals full"
    r
  }))
}

item5a <- bind_rows(res_full, res_no_j)
write.csv(item5a, file.path(OUT, "item5a_jflag_robustness.csv"), row.names=FALSE)
cat("Saved item5a_jflag_robustness.csv\n")
print(item5a)

# ============================================================
# 5b: 2014-2016 triple-overlap comparison
# ============================================================
cat("\n=== 5b: 2014-2016 triple-overlap ===\n")
# Compare CBP vs QCEW estimates for the 2014-2016 overlapping period
# (QCEW runs 2014-2019 in original; CBP ends 2016)
qcew_bcp <- read.csv(file.path(OUT, "events_qcew_bcp_2025.csv"), stringsAsFactors=FALSE)
qcew_bcp$year <- as.integer(qcew_bcp$year)
qcew_bcp$statefips <- as.integer(qcew_bcp$statefips)
qcew_bcp$pair_id_num <- as.numeric(qcew_bcp$pair_id_num)

# Restrict to 2014-2016 events (or events that fall in those years)
# "Triple overlap" = years where both CBP (2016 end) and QCEW (original 2019 end) cover
cbp_overlap <- cbp_bcp %>% filter(year >= 2014, year <= 2016)
qcew_overlap <- qcew_bcp %>% filter(year >= 2014, year <= 2016)

cat("CBP 2014-2016 rows:", nrow(cbp_overlap), "\n")
cat("QCEW 2014-2016 rows:", nrow(qcew_overlap), "\n")

res_cbp_14_16 <- bind_rows(lapply(0:5, function(h)
  run_lpdid_simple(cbp_overlap, "CBP_2014_2016", h)))
res_qcew_14_16 <- bind_rows(lapply(0:5, function(h)
  run_lpdid_simple(qcew_overlap, "QCEW_2014_2016", h)))

item5b <- bind_rows(res_cbp_14_16, res_qcew_14_16)
write.csv(item5b, file.path(OUT, "item5b_triple_overlap.csv"), row.names=FALSE)
cat("Saved item5b_triple_overlap.csv\n")
print(item5b)

cat("\n=== DONE: 08_item5_noise_checks.R ===\n")
