#!/usr/bin/env Rscript
# LP-DiD grid for the common-pairs restriction variant.
# BCP: restricted to 840 pairs appearing in both CBP-2023 and QCEW-2025.
# MSCZ: restricted to 182 CZ-state pairs in both.
# 32 cells (same grid as main analysis) but on common-pairs subsets.
# Results saved to per_cell_coefs_common/ and common_pairs_grid.csv.

suppressPackageStartupMessages({
  library(fixest); library(dplyr)
})

WS  <- "/workspace/eval/followup/003-001-living-update-cont2"
DATA <- file.path(WS, "workspace/data")
OUT  <- file.path(WS, "results")
dir.create(file.path(OUT, "per_cell_coefs_common"), showWarnings=FALSE)

cat("Loading common-pairs event datasets...\n")
cbp_bcp   <- read.csv(file.path(DATA, "events_cbp_bcp_2023_common.csv"),  stringsAsFactors=FALSE)
cbp_mscz  <- read.csv(file.path(DATA, "events_cbp_mscz_2023_common.csv"), stringsAsFactors=FALSE)
qcew_bcp  <- read.csv(file.path(DATA, "events_qcew_bcp_2025_common.csv"), stringsAsFactors=FALSE)
qcew_mscz <- read.csv(file.path(DATA, "events_qcew_mscz_2025_common.csv"),stringsAsFactors=FALSE)

for (nm in c("cbp_bcp","cbp_mscz","qcew_bcp","qcew_mscz")) {
  df <- get(nm); df$year <- as.integer(df$year)
  df$statefips <- as.integer(df$statefips)
  df$pair_id_num <- as.numeric(df$pair_id_num)
  assign(nm, df)
}
cat("Row counts: CBP BCP", nrow(cbp_bcp), "MSCZ", nrow(cbp_mscz),
    "QCEW BCP", nrow(qcew_bcp), "MSCZ", nrow(qcew_mscz), "\n")

cells <- list(
  list(source="cbp", design="bcp",  df_name="cbp_bcp"),
  list(source="cbp", design="mscz", df_name="cbp_mscz"),
  list(source="qcew",design="bcp",  df_name="qcew_bcp"),
  list(source="qcew",design="mscz", df_name="qcew_mscz")
)

run_lpdid_cell <- function(df, cell, weighted, full_window, ex_covid) {
  if (ex_covid) df <- df %>% filter(!year %in% c(2020, 2021))
  if (full_window) {
    df_use <- df %>% filter(!is.na(lemp75_dif9))
  } else {
    df_use <- df %>% filter(!is.na(lemp75_dif4))
  }
  if (nrow(df_use) < 10) return(NULL)
  if (weighted && "pop" %in% names(df_use)) {
    df_use$weight <- df_use$pop
    df_use$weight[is.na(df_use$weight) | df_use$weight <= 0] <- 1
    wtarg <- ~ weight
  } else {
    wtarg <- NULL
  }
  coef_rows <- list()
  for (h in 0:5) {
    dif_num  <- h + 4
    out_col  <- paste0("lemp75_dif", dif_num)
    inst_col <- paste0("lmw_dif", dif_num)
    if (!(out_col %in% names(df_use))) next
    df_h <- df_use %>% filter(!is.na(.data[[out_col]]))
    if (nrow(df_h) < 10) next
    form <- as.formula(paste0(out_col, " ~ ", inst_col, " | pair_id_num^year"))
    tryCatch({
      fit <- if (!is.null(wtarg)) feols(form, data=df_h, cluster=~statefips, weights=wtarg)
             else feols(form, data=df_h, cluster=~statefips)
      coef_rows[[length(coef_rows)+1]] <- data.frame(
        h=h, beta=coef(fit)[inst_col], se=se(fit)[inst_col],
        ci95_lo = coef(fit)[inst_col] - 1.96*se(fit)[inst_col],
        ci95_hi = coef(fit)[inst_col] + 1.96*se(fit)[inst_col],
        n = nrow(df_h), stringsAsFactors=FALSE)
    }, error=function(e) NULL)
  }
  if (length(coef_rows)==0) return(NULL)
  do.call(rbind, coef_rows)
}

results <- list()
cat("\nRunning 32-cell LP-DiD (common pairs)...\n")

for (cell in cells) {
  df0 <- get(cell$df_name)
  src <- cell$source; des <- cell$design
  for (wtd in c(FALSE, TRUE)) {
    wt_lbl <- if (wtd) "wtd" else "unwtd"
    for (fw in c(TRUE, FALSE)) {
      win_lbl <- if (fw) "full" else "vary"
      for (excovid in c(FALSE, TRUE)) {
        cov_lbl <- if (excovid) "exCOVID" else "allYrs"
        cell_key <- paste(src, des, wt_lbl, win_lbl, cov_lbl, sep="_")
        coef_df <- run_lpdid_cell(df0, cell, wtd, fw, excovid)
        if (!is.null(coef_df)) {
          out_csv <- file.path(OUT, "per_cell_coefs_common",
                               paste0(cell_key, "_common.csv"))
          write.csv(coef_df, out_csv, row.names=FALSE)
          n_events <- sum(df0$event_combined == 1, na.rm=TRUE)
          avg_b <- mean(coef_df$beta, na.rm=TRUE)
          cat(sprintf("  %-45s: avg_beta=%+.3f events=%d\n", cell_key, avg_b, n_events))
          results[[cell_key]] <- coef_df
        } else {
          cat(sprintf("  %-45s: INSUFFICIENT DATA\n", cell_key))
          results[[cell_key]] <- data.frame(h=integer(0), beta=numeric(0), se=numeric(0),
                                             ci95_lo=numeric(0), ci95_hi=numeric(0), n=integer(0))
        }
      }
    }
  }
}

# Summary grid CSV
grid_rows <- lapply(names(results), function(nm) {
  df <- results[[nm]]
  if (nrow(df) == 0) return(data.frame(cell=nm, h0_beta=NA, h0_se=NA, h5_beta=NA, h5_se=NA,
                                        avg_b=NA, computed=FALSE, stringsAsFactors=FALSE))
  h0 <- df[df$h==0,]; h5 <- df[df$h==5,]
  data.frame(cell=nm,
    h0_beta=if(nrow(h0)>0) h0$beta else NA,
    h0_se  =if(nrow(h0)>0) h0$se   else NA,
    h5_beta=if(nrow(h5)>0) h5$beta else NA,
    h5_se  =if(nrow(h5)>0) h5$se   else NA,
    avg_b  =mean(df$beta, na.rm=TRUE),
    computed=TRUE, stringsAsFactors=FALSE)
})
grid_df <- do.call(rbind, grid_rows)
write.csv(grid_df, file.path(OUT, "common_pairs_grid.csv"), row.names=FALSE)
cat("\nSaved common_pairs_grid.csv (", nrow(grid_df), "rows)\n")
cat("Done.\n")
