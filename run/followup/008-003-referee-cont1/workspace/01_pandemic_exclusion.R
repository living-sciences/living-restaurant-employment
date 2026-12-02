#!/usr/bin/env Rscript
# Item 1: Pandemic outcome-year exclusion
# Re-run 4 headline cells (cbp_bcp/mscz unwtd full, qcew_bcp/mscz unwtd full)
# with THREE variants:
#   allYrs       - no exclusion (original)
#   exCohort     - drop event cohorts 2020-21 (existing ex_covid variant)
#   exOutcomeYr  - drop observations where outcome year falls in 2020-21 (NEW)
# h=0-8; also cohort split (pre-2010 vs 2013-2017) at h=4-8.

suppressPackageStartupMessages({
  library(fixest); library(dplyr); library(tidyr)
})

PREV  <- "/workspace/eval/followup/007-002b-residuals/results"
OUT   <- "/workspace/eval/followup/008-003-referee-cont1/results"
dir.create(OUT, showWarnings=FALSE, recursive=TRUE)

# ============================================================
# Load event datasets (from 007 results)
# ============================================================
cat("Loading event datasets...\n")
cbp_bcp   <- read.csv(file.path(PREV, "events_cbp_bcp_2023.csv"),  stringsAsFactors=FALSE)
cbp_mscz  <- read.csv(file.path(PREV, "events_cbp_mscz_2023.csv"), stringsAsFactors=FALSE)
qcew_bcp  <- read.csv(file.path(PREV, "events_qcew_bcp_2025.csv"), stringsAsFactors=FALSE)
qcew_mscz <- read.csv(file.path(PREV, "events_qcew_mscz_2025.csv"),stringsAsFactors=FALSE)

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
# LP-DiD runner with configurable exclusion variant
# variant: "allYrs" | "exCohort" | "exOutcomeYr"
# ============================================================
run_headline_cell <- function(df, variant, full_window=TRUE) {
  # Apply full-window filter (5-year window: requires dif9 valid)
  if (full_window) {
    df_use <- df %>% filter(!is.na(lemp75_dif9))
  } else {
    df_use <- df
  }

  # Cohort-level exclusion (existing ex_covid: drops year=2020,2021 from base)
  if (variant == "exCohort") {
    df_use <- df_use %>% filter(!year %in% c(2020L, 2021L))
  }

  h_seq <- 0:8
  results <- list()
  row_counts <- list()

  for (h in h_seq) {
    dif_num <- h + 4L
    y_var   <- paste0("lemp75_dif", dif_num)
    x_var   <- paste0("lmw_dif",    dif_num)

    if (!y_var %in% names(df_use) || !x_var %in% names(df_use)) next

    df_h <- df_use %>%
      filter(!is.na(.data[[y_var]]), !is.na(.data[[x_var]]),
             !is.na(pair_id_num), !is.na(year))

    # Outcome-year exclusion: at horizon h, outcome year = year + h
    # Drop rows where (year + h) ∈ {2020, 2021}
    if (variant == "exOutcomeYr") {
      drop_years <- c(2020L - as.integer(h), 2021L - as.integer(h))
      df_h <- df_h %>% filter(!year %in% drop_years)
    }

    if (nrow(df_h) < 100) {
      cat("  h=", h, "variant=", variant, ": only", nrow(df_h), "obs, skipping\n")
      next
    }

    # Treated row count (event_combined=1)
    n_treated <- sum(df_h$event_combined == 1, na.rm=TRUE)
    # Pandemic outcome rows that WOULD have been included but are dropped
    if (variant == "exOutcomeYr") {
      drop_years2 <- c(2020L - as.integer(h), 2021L - as.integer(h))
      df_h_all <- df_use %>%
        filter(!is.na(.data[[y_var]]), !is.na(.data[[x_var]]),
               !is.na(pair_id_num), !is.na(year))
      n_pandemic_treated <- sum(
        df_h_all$year %in% drop_years2 & df_h_all$event_combined == 1, na.rm=TRUE
      )
    } else {
      n_pandemic_treated <- NA
    }

    formula_str <- paste0(y_var, " ~ ", x_var, " | pair_id_num^year")

    tryCatch({
      fit <- feols(as.formula(formula_str), data=df_h,
                   cluster=~statefips, warn=FALSE, notes=FALSE)
      coef_val <- coef(fit)[x_var]
      se_val   <- se(fit, cluster=~statefips)[x_var]
      n_obs    <- nobs(fit)

      results[[length(results)+1]] <- data.frame(
        h=h, variant=variant,
        coef=coef_val, se=se_val,
        ci95_lo=coef_val - 1.96*se_val,
        ci95_hi=coef_val + 1.96*se_val,
        n_obs=n_obs,
        n_treated=n_treated,
        n_pandemic_treated_dropped=n_pandemic_treated,
        stringsAsFactors=FALSE
      )
    }, error=function(e) {
      cat("  h=", h, "variant=", variant, ": error:", conditionMessage(e), "\n")
    })
  }

  if (length(results) > 0) bind_rows(results) else data.frame()
}

# ============================================================
# Run the 4 headline cells × 3 variants
# ============================================================
cells <- list(
  list(name="cbp_bcp",   df="cbp_bcp",   label="CBP BCP"),
  list(name="cbp_mscz",  df="cbp_mscz",  label="CBP MSCZ"),
  list(name="qcew_bcp",  df="qcew_bcp",  label="QCEW BCP"),
  list(name="qcew_mscz", df="qcew_mscz", label="QCEW MSCZ")
)

variants <- c("allYrs", "exCohort", "exOutcomeYr")
all_results <- list()

for (cell in cells) {
  df <- get(cell$df)
  for (v in variants) {
    cat("Running", cell$name, "variant:", v, "\n")
    res <- run_headline_cell(df, v, full_window=TRUE)
    if (nrow(res) > 0) {
      res$cell  <- cell$name
      res$label <- cell$label
      all_results[[paste0(cell$name,"_",v)]] <- res
    }
  }
}

pandemic_grid <- bind_rows(all_results)
write.csv(pandemic_grid,
          file.path(OUT, "pandemic_exclusion_grid.csv"), row.names=FALSE)
cat("Saved pandemic_exclusion_grid.csv:", nrow(pandemic_grid), "rows\n")

# ============================================================
# Summary: pooled h=0-8 and late horizons h=4-8
# ============================================================
summary_tbl <- pandemic_grid %>%
  filter(!is.na(coef)) %>%
  group_by(cell, label, variant) %>%
  summarise(
    h_range = paste0(min(h), "-", max(h)),
    n_horizons = n(),
    pooled_h08_mean = mean(coef, na.rm=TRUE),
    pooled_h48_mean = mean(coef[h >= 4], na.rm=TRUE),
    n_h48_horizons  = sum(h >= 4),
    coef_h0 = coef[h==0][1],
    coef_h5 = coef[h==5][1],
    coef_h8 = coef[h==8][1],
    .groups="drop"
  )

write.csv(summary_tbl,
          file.path(OUT, "pandemic_exclusion_summary.csv"), row.names=FALSE)
cat("Saved pandemic_exclusion_summary.csv\n")
print(summary_tbl[, c("cell","variant","pooled_h08_mean","pooled_h48_mean","coef_h5","coef_h8")])

# ============================================================
# Cohort split at h=4-8 (pre-2010 vs 2013-2017)
# For allYrs only (baseline); then exOutcomeYr
# "pre-2010": event_year ∈ {1992,1994,1995,1998,1999,2000,2002}
# "2013-2017": event_year ∈ {2013,2014,2015,2016,2017}
# ============================================================
cat("\n=== Cohort split (h=4-8) ===\n")

pre2010_cohorts   <- c(1992L,1994L,1995L,1998L,1999L,2000L,2002L)
c20132017_cohorts <- c(2013L,2014L,2015L,2016L,2017L)

run_cohort_split <- function(df, variant, full_window=TRUE) {
  if (full_window) df_use <- df %>% filter(!is.na(lemp75_dif9)) else df_use <- df

  h_seq <- 4:8
  results <- list()

  for (h in h_seq) {
    dif_num <- h + 4L
    y_var   <- paste0("lemp75_dif", dif_num)
    x_var   <- paste0("lmw_dif",    dif_num)
    if (!y_var %in% names(df_use) || !x_var %in% names(df_use)) next

    for (cohort_grp in c("pre2010","c20132017","all")) {
      df_h <- df_use %>%
        filter(!is.na(.data[[y_var]]), !is.na(.data[[x_var]]),
               !is.na(pair_id_num), !is.na(year))

      # Cohort filter
      if (cohort_grp == "pre2010") {
        df_h <- df_h %>% filter(year %in% pre2010_cohorts)
      } else if (cohort_grp == "c20132017") {
        df_h <- df_h %>% filter(year %in% c20132017_cohorts)
      }

      # Outcome-year exclusion
      if (variant == "exOutcomeYr") {
        drop_years <- c(2020L - as.integer(h), 2021L - as.integer(h))
        df_h <- df_h %>% filter(!year %in% drop_years)
      }

      if (nrow(df_h) < 50) {
        cat("  h=", h, "cohort=", cohort_grp, "variant=", variant, ": only",
            nrow(df_h), "obs, skipping\n")
        next
      }

      n_treated <- sum(df_h$event_combined == 1, na.rm=TRUE)

      formula_str <- paste0(y_var, " ~ ", x_var, " | pair_id_num^year")
      tryCatch({
        fit <- feols(as.formula(formula_str), data=df_h,
                     cluster=~statefips, warn=FALSE, notes=FALSE)
        coef_val <- coef(fit)[x_var]
        se_val   <- se(fit, cluster=~statefips)[x_var]
        results[[length(results)+1]] <- data.frame(
          h=h, cohort_group=cohort_grp, variant=variant,
          coef=coef_val, se=se_val,
          ci95_lo=coef_val - 1.96*se_val,
          ci95_hi=coef_val + 1.96*se_val,
          n_obs=nobs(fit), n_treated=n_treated,
          stringsAsFactors=FALSE
        )
      }, error=function(e) {
        cat("  cohort h=", h, cohort_grp, variant, "error:", conditionMessage(e), "\n")
      })
    }
  }
  if (length(results) > 0) bind_rows(results) else data.frame()
}

cohort_split_results <- list()
for (cell in cells) {
  df <- get(cell$df)
  for (v in c("allYrs","exOutcomeYr")) {
    cat("Cohort split:", cell$name, "variant:", v, "\n")
    res <- run_cohort_split(df, v, full_window=TRUE)
    if (nrow(res) > 0) {
      res$cell  <- cell$name
      res$label <- cell$label
      cohort_split_results[[paste0(cell$name,"_",v)]] <- res
    }
  }
}

cohort_split <- bind_rows(cohort_split_results)
write.csv(cohort_split,
          file.path(OUT, "cohort_split_h48.csv"), row.names=FALSE)
cat("Saved cohort_split_h48.csv:", nrow(cohort_split), "rows\n")
print(cohort_split %>% filter(cell=="cbp_bcp") %>%
      select(h, cohort_group, variant, coef, se, n_treated))

cat("\n=== DONE: 01_pandemic_exclusion.R ===\n")
