#!/usr/bin/env Rscript -I
# LP-DiD for h=6, 7, 8 on the extended event datasets.
# Runs the same 32-cell grid as 06_lpdid_grid.R but for horizons h=6..8 (dif10..dif12).
# Outcomes: lemp75 (log employment) and lepop75 (log employment rate).
# Uses varying-window (obs with the target dif not NA) since full-window for h=6..8
# would require all 9 post-event periods — not meaningful for the exchange design.

suppressPackageStartupMessages({
  library(fixest); library(dplyr)
})

WS  <- "/workspace/eval/followup/003-001-living-update-cont2"
DATA <- file.path(WS, "workspace/data")
OUT  <- file.path(WS, "results")
dir.create(file.path(OUT, "per_cell_coefs_h68"), showWarnings=FALSE)

cat("Loading h=6..8 extended event datasets...\n")
cbp_bcp   <- read.csv(file.path(DATA, "events_cbp_bcp_2023_h8.csv"),  stringsAsFactors=FALSE)
cbp_mscz  <- read.csv(file.path(DATA, "events_cbp_mscz_2023_h8.csv"), stringsAsFactors=FALSE)
qcew_bcp  <- read.csv(file.path(DATA, "events_qcew_bcp_2025_h8.csv"), stringsAsFactors=FALSE)
qcew_mscz <- read.csv(file.path(DATA, "events_qcew_mscz_2025_h8.csv"),stringsAsFactors=FALSE)

for (nm in c("cbp_bcp","cbp_mscz","qcew_bcp","qcew_mscz")) {
  df <- get(nm)
  df$year       <- as.integer(df$year)
  df$statefips  <- as.integer(df$statefips)
  df$pair_id_num <- as.numeric(df$pair_id_num)
  assign(nm, df)
}

cat("Row counts: CBP BCP", nrow(cbp_bcp), "MSCZ", nrow(cbp_mscz),
    "QCEW BCP", nrow(qcew_bcp), "MSCZ", nrow(qcew_mscz), "\n")

# Dif-to-horizon mapping:
# dif4=h0, dif5=h1, dif6=h2, dif7=h3, dif8=h4, dif9=h5
# dif10=h6, dif11=h7, dif12=h8
h_to_dif <- function(h) h + 4   # dif index = h + 4

# Cell definitions (same as 06_lpdid_grid.R)
cells <- list(
  list(source="cbp", design="bcp",  df_name="cbp_bcp",   unit_var="pair_id_num", endy=2023),
  list(source="cbp", design="mscz", df_name="cbp_mscz",  unit_var="pair_id_num", endy=2023),
  list(source="qcew",design="bcp",  df_name="qcew_bcp",  unit_var="pair_id_num", endy=2025),
  list(source="qcew",design="mscz", df_name="qcew_mscz", unit_var="pair_id_num", endy=2025)
)

results <- list()
wt_rows <- list()

run_lpdid_h <- function(df, cell, weighted, ex_covid, h, dif_num) {
  outcome_col <- paste0("lemp75_dif", dif_num)
  inst_col    <- paste0("lmw_dif", dif_num)

  if (!(outcome_col %in% names(df))) {
    return(list(beta=NA, se=NA, n=NA, blocker=paste("column", outcome_col, "not found")))
  }

  # Varying window: include obs where outcome dif is not NA
  df_use <- df %>% filter(!is.na(.data[[outcome_col]]))

  # COVID exclusion
  if (ex_covid) df_use <- df_use %>% filter(!year %in% c(2020, 2021))

  if (nrow(df_use) < 10) {
    return(list(beta=NA, se=NA, n=nrow(df_use),
                blocker=paste("n <10:", nrow(df_use), "obs for h=", h)))
  }

  # Count events
  n_events <- sum(df_use$event_combined == 1, na.rm=TRUE)
  if (n_events < 2) {
    return(list(beta=NA, se=NA, n=nrow(df_use),
                blocker=paste("n_events <2:", n_events, "events for h=", h)))
  }

  # Population weight
  if (weighted && "pop" %in% names(df_use)) {
    df_use$weight <- df_use$pop
    df_use$weight[is.na(df_use$weight) | df_use$weight <= 0] <- 1
    wtarg <- ~ weight
  } else {
    wtarg <- NULL
  }

  # Regression: feols(outcome_dif ~ inst_dif | unit^year)
  form <- as.formula(paste0(outcome_col, " ~ ", inst_col, " | pair_id_num^year"))
  tryCatch({
    if (!is.null(wtarg)) {
      fit <- feols(form, data=df_use, cluster=~statefips, weights=wtarg)
    } else {
      fit <- feols(form, data=df_use, cluster=~statefips)
    }
    beta <- coef(fit)[inst_col]
    se   <- se(fit)[inst_col]
    list(beta=beta, se=se, n=nrow(df_use), n_events=n_events, blocker=NA)
  }, error=function(e) {
    list(beta=NA, se=NA, n=nrow(df_use), blocker=paste("feols error:", conditionMessage(e)))
  })
}

cat("\nRunning LP-DiD for h=6, 7, 8...\n")

for (cell in cells) {
  df0 <- get(cell$df_name)
  src <- cell$source; des <- cell$design

  for (wtd in c(FALSE, TRUE)) {
    wt_lbl <- if (wtd) "wtd" else "unwtd"
    for (excovid in c(FALSE, TRUE)) {
      cov_lbl <- if (excovid) "exCOVID" else "allYrs"
      cell_key <- paste(src, des, wt_lbl, "vary", cov_lbl, sep="_")
      cat("  Cell:", cell_key, "\n")

      coef_rows <- list()
      for (h in 6:8) {
        dif_num <- h_to_dif(h)
        res <- run_lpdid_h(df0, cell, wtd, excovid, h, dif_num)
        coef_rows[[length(coef_rows)+1]] <- data.frame(
          cell = cell_key,
          h = h,
          beta = res$beta,
          se   = res$se,
          n    = res$n,
          n_events = if (!is.null(res$n_events)) res$n_events else NA,
          blocker = if (!is.na(res$blocker)) res$blocker else "",
          stringsAsFactors=FALSE
        )
        cat("    h=", h, ": beta=", round(res$beta, 4),
            "se=", round(res$se, 4), "n=", res$n, "\n")
      }
      coef_df <- do.call(rbind, coef_rows)

      # Save per-cell coefficient CSV for h=6..8
      out_csv <- file.path(OUT, "per_cell_coefs_h68",
                           paste0(src,"_",des,"_",wt_lbl,"_vary_",cov_lbl,"_h68.csv"))
      write.csv(coef_df, out_csv, row.names=FALSE)
      results[[cell_key]] <- coef_df
    }
  }
}

# Aggregate into a summary CSV
all_coefs <- do.call(rbind, results)
write.csv(all_coefs, file.path(OUT, "grid_h68_coefs.csv"), row.names=FALSE)
cat("\nSaved grid_h68_coefs.csv\n")

# Print summary
cat("\n=== h=6..8 Summary ===\n")
print(all_coefs[all_coefs$blocker == "",])

cat("\n=== Blockers ===\n")
print(all_coefs[all_coefs$blocker != "",c("cell","h","blocker")])

cat("\nDone.\n")
