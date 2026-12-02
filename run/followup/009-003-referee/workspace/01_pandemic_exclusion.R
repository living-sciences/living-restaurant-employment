#!/usr/bin/env Rscript -I
# Item 1: Pandemic outcome-year exclusion and cohort split
# Referee concern 1: drop OUTCOME years 2020-21 (not event cohorts) from h=0-8
# Four headline cells: cbp_bcp_unwtd_full + qcew_bcp_unwtd_full +
#                      cbp_mscz_unwtd_full + qcew_mscz_unwtd_full
# Cohort split: pre-2010 vs 2013-2017 events, h=4-8

suppressPackageStartupMessages({
  library(fixest); library(dplyr); library(tidyr)
})

OUT007 <- "/workspace/eval/followup/007-002b-residuals/results"
OUT    <- "/workspace/eval/followup/009-003-referee/results"
dir.create(OUT, showWarnings=FALSE, recursive=TRUE)

# ============================================================
# Load event datasets
# ============================================================
cat("Loading event datasets...\n")
cbp_bcp   <- read.csv(file.path(OUT007, "events_cbp_bcp_2023.csv"),  stringsAsFactors=FALSE)
cbp_mscz  <- read.csv(file.path(OUT007, "events_cbp_mscz_2023.csv"), stringsAsFactors=FALSE)
qcew_bcp  <- read.csv(file.path(OUT007, "events_qcew_bcp_2025.csv"), stringsAsFactors=FALSE)
qcew_mscz <- read.csv(file.path(OUT007, "events_qcew_mscz_2025.csv"),stringsAsFactors=FALSE)

for (nm in c("cbp_bcp","cbp_mscz","qcew_bcp","qcew_mscz")) {
  df <- get(nm)
  df$year       <- as.integer(df$year)
  df$statefips  <- as.integer(df$statefips)
  df$pair_id_num <- as.numeric(df$pair_id_num)
  assign(nm, df)
}

cat("Rows: CBP BCP", nrow(cbp_bcp), "MSCZ", nrow(cbp_mscz),
    "QCEW BCP", nrow(qcew_bcp), "MSCZ", nrow(qcew_mscz), "\n")

# ============================================================
# LP-DiD runner with OUTCOME-YEAR pandemic filter
# ============================================================
# Key: for horizon h, outcome year = year + h (where year = event cohort year)
# Pandemic outcome-year filter: drop rows where year+h in {2020,2021}
# i.e., drop rows where year in {2020-h, 2021-h} for each h

run_lpdid_outcome_excl <- function(df, full_window, ex_outcome_yr, cohort_subset=NULL) {
  # Apply full-window filter
  if (full_window) {
    df_use <- df %>% filter(!is.na(lemp75_dif9))
  } else {
    df_use <- df
  }

  # Apply cohort subset filter if requested
  if (!is.null(cohort_subset)) {
    df_use <- df_use %>% filter(year %in% cohort_subset)
  }

  h_seq <- 0:8
  results <- list()

  for (h in h_seq) {
    dif_num <- h + 4
    y_var   <- paste0("lemp75_dif", dif_num)
    x_var   <- paste0("lmw_dif",    dif_num)
    if (!y_var %in% names(df_use) || !x_var %in% names(df_use)) next

    df_h <- df_use %>%
      filter(!is.na(.data[[y_var]]), !is.na(.data[[x_var]]),
             !is.na(pair_id_num), !is.na(year))

    # Outcome-year pandemic exclusion: drop rows where year+h in {2020,2021}
    if (ex_outcome_yr) {
      pand_years <- c(2020 - h, 2021 - h)
      n_before <- nrow(df_h)
      df_h <- df_h %>% filter(!(year %in% pand_years))
      n_after  <- nrow(df_h)
      if (h >= 4) {
        cat(sprintf("  h=%d: dropped %d pandemic-outcome rows (year in {%d,%d}), %d -> %d\n",
                    h, n_before-n_after, pand_years[1], pand_years[2], n_before, n_after))
      }
    }

    if (nrow(df_h) < 100) {
      cat("  h=", h, ": insufficient obs, skipping\n")
      next
    }

    # Count treated rows at this horizon
    n_treated <- sum(df_h$event_combined == 1, na.rm=TRUE)

    tryCatch({
      fit <- feols(as.formula(paste0(y_var, " ~ ", x_var, " | pair_id_num^year")),
                   data=df_h, cluster=~statefips, warn=FALSE, notes=FALSE)
      coef_val <- coef(fit)[x_var]
      se_val   <- se(fit, cluster=~statefips)[x_var]
      n_obs    <- nobs(fit)
      n_clust  <- length(unique(df_h$statefips[!is.na(df_h$statefips)]))

      results[[length(results)+1]] <- data.frame(
        h=h, coef=coef_val, se=se_val,
        ci95_lo=coef_val - 1.96*se_val,
        ci95_hi=coef_val + 1.96*se_val,
        n_obs=n_obs, n_clusters=n_clust,
        n_treated=n_treated,
        stringsAsFactors=FALSE
      )
    }, error=function(e) {
      cat("  h=", h, ": error:", conditionMessage(e), "\n")
    })
  }

  if (length(results) > 0) bind_rows(results) else data.frame()
}

# ============================================================
# Run 4 headline cells: original + outcome-year exclusion
# ============================================================
cells <- list(
  list(name="cbp_bcp_unwtd_full",   df=cbp_bcp,   source="cbp",  design="bcp"),
  list(name="qcew_bcp_unwtd_full",  df=qcew_bcp,  source="qcew", design="bcp"),
  list(name="cbp_mscz_unwtd_full",  df=cbp_mscz,  source="cbp",  design="mscz"),
  list(name="qcew_mscz_unwtd_full", df=qcew_mscz, source="qcew", design="mscz")
)

excl_results <- list()

for (cell in cells) {
  cat("\n=== Cell:", cell$name, "===\n")

  # Original (all outcome years)
  cat("  Original (all years)...\n")
  res_orig <- run_lpdid_outcome_excl(cell$df, full_window=TRUE, ex_outcome_yr=FALSE)
  if (nrow(res_orig) > 0) {
    res_orig$cell_id  <- cell$name
    res_orig$source   <- cell$source
    res_orig$design   <- cell$design
    res_orig$variant  <- "original"
    excl_results[[paste0(cell$name, "_orig")]] <- res_orig
  }

  # Outcome-year exclusion (drop outcome years 2020-21)
  cat("  Outcome-year exclusion (drop outcome years 2020-21)...\n")
  res_excl <- run_lpdid_outcome_excl(cell$df, full_window=TRUE, ex_outcome_yr=TRUE)
  if (nrow(res_excl) > 0) {
    res_excl$cell_id  <- cell$name
    res_excl$source   <- cell$source
    res_excl$design   <- cell$design
    res_excl$variant  <- "excl_outcome_yr"
    excl_results[[paste0(cell$name, "_excl")]] <- res_excl
  }
}

excl_all <- bind_rows(excl_results)
write.csv(excl_all, file.path(OUT, "pandemic_exclusion_grid.csv"), row.names=FALSE)
cat("\nSaved pandemic_exclusion_grid.csv:", nrow(excl_all), "rows\n")

# ============================================================
# Cohort split at h=4-8 for CBP BCP and QCEW BCP
# pre-2010 cohorts: year <= 2009 (from event list: 1992,1994,1995,1998,1999,2000,2002,2004,2005,2006)
# 2013-2017 cohorts: year 2013-2017
# ============================================================
cat("\n=== Cohort split h=4-8 ===\n")

# Define cohort groups from event_list
cbp_events <- read.csv(file.path(OUT007, "event_list_cbp_2023.csv"), stringsAsFactors=FALSE)
qcew_events <- read.csv(file.path(OUT007, "event_list_qcew_2025.csv"), stringsAsFactors=FALSE)
cat("CBP event years:", sort(unique(cbp_events$year)), "\n")
cat("QCEW event years:", sort(unique(qcew_events$year)), "\n")

pre2010_cbp  <- unique(cbp_events$year[cbp_events$year < 2010])
wave15_cbp   <- unique(cbp_events$year[cbp_events$year >= 2013 & cbp_events$year <= 2017])
pre2010_qcew <- unique(qcew_events$year[qcew_events$year < 2010])
wave15_qcew  <- unique(qcew_events$year[qcew_events$year >= 2013 & qcew_events$year <= 2017])

cat("CBP pre-2010 event years:", sort(pre2010_cbp), "\n")
cat("CBP 2013-2017 event years:", sort(wave15_cbp), "\n")
cat("QCEW pre-2010 event years:", sort(pre2010_qcew), "\n")
cat("QCEW 2013-2017 event years:", sort(wave15_qcew), "\n")

run_cohort_split <- function(df, source, design, cohort_group, cohort_years, h_range=4:8) {
  # Apply full-window filter
  df_full <- df %>% filter(!is.na(lemp75_dif9))
  # Apply cohort filter
  df_cohort <- df_full %>% filter(year %in% cohort_years)
  cat(sprintf("  %s/%s/%s: %d rows after cohort filter\n",
              source, design, cohort_group, nrow(df_cohort)))

  results <- list()
  for (h in h_range) {
    dif_num <- h + 4
    y_var   <- paste0("lemp75_dif", dif_num)
    x_var   <- paste0("lmw_dif",    dif_num)
    if (!y_var %in% names(df_cohort) || !x_var %in% names(df_cohort)) next

    df_h <- df_cohort %>%
      filter(!is.na(.data[[y_var]]), !is.na(.data[[x_var]]),
             !is.na(pair_id_num), !is.na(year))
    if (nrow(df_h) < 20) {
      cat(sprintf("    h=%d: only %d rows, skipping\n", h, nrow(df_h)))
      next
    }
    n_treated <- sum(df_h$event_combined == 1, na.rm=TRUE)
    n_pand    <- sum(df_h$year %in% c(2020-h, 2021-h), na.rm=TRUE)

    tryCatch({
      fit <- feols(as.formula(paste0(y_var, " ~ ", x_var, " | pair_id_num^year")),
                   data=df_h, cluster=~statefips, warn=FALSE, notes=FALSE)
      coef_val <- coef(fit)[x_var]
      se_val   <- se(fit, cluster=~statefips)[x_var]
      n_obs    <- nobs(fit)
      n_clust  <- length(unique(df_h$statefips[!is.na(df_h$statefips)]))

      results[[length(results)+1]] <- data.frame(
        h=h, source=source, design=design, cohort_group=cohort_group,
        coef=coef_val, se=se_val,
        ci95_lo=coef_val - 1.96*se_val,
        ci95_hi=coef_val + 1.96*se_val,
        n_obs=n_obs, n_clusters=n_clust,
        n_treated=n_treated,
        n_pandemic_outcome_rows=n_pand,
        stringsAsFactors=FALSE
      )
    }, error=function(e) {
      cat(sprintf("    h=%d error: %s\n", h, conditionMessage(e)))
    })
  }
  if (length(results) > 0) bind_rows(results) else data.frame()
}

split_results <- list()

for (cell_info in list(
  list(df=cbp_bcp,  source="cbp",  design="bcp",
       pre=pre2010_cbp, wave=wave15_cbp),
  list(df=qcew_bcp, source="qcew", design="bcp",
       pre=pre2010_qcew, wave=wave15_qcew)
)) {
  cat(sprintf("\n--- %s / %s ---\n", cell_info$source, cell_info$design))
  r_pre  <- run_cohort_split(cell_info$df, cell_info$source, cell_info$design,
                              "pre_2010", cell_info$pre)
  r_wave <- run_cohort_split(cell_info$df, cell_info$source, cell_info$design,
                              "wave_2013_2017", cell_info$wave)
  split_results <- c(split_results, list(r_pre, r_wave))
}

split_all <- bind_rows(split_results)
write.csv(split_all, file.path(OUT, "cohort_split_h48.csv"), row.names=FALSE)
cat("\nSaved cohort_split_h48.csv:", nrow(split_all), "rows\n")

cat("\n=== DONE: 01_pandemic_exclusion.R ===\n")
