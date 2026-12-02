#!/usr/bin/env Rscript
# LP-DiD h=6-8 full 32-cell grid for 001b.
# Uses event datasets extended with dif10/dif11/dif12 from cont2 (003 session),
# which are equivalent to re-running event detection with n_leads=8.
# For h=6-8, full-window and varying-window collapse to the same filter
# (obs where target dif is non-NA), since the exchange design has no h>5 full-window.
# Outputs:
#   grid_results_h68.csv  - one row per cell×horizon supported + blocker rows for unsupported
#   grid_h68_coefs_all.csv - detailed coefficients

suppressPackageStartupMessages({
  library(fixest); library(dplyr)
})

CONT2  <- "/workspace/eval/followup/003-001-living-update-cont2/workspace/data"
CONT3  <- "/workspace/eval/followup/004-001-living-update-cont3/results"
OUT    <- "/workspace/eval/followup/005-001b-horizons/results"
dir.create(OUT, showWarnings=FALSE, recursive=TRUE)

cat("Loading h=8 extended event datasets (from cont2)...\n")
cbp_bcp   <- read.csv(file.path(CONT2, "events_cbp_bcp_2023_h8.csv"),  stringsAsFactors=FALSE)
cbp_mscz  <- read.csv(file.path(CONT2, "events_cbp_mscz_2023_h8.csv"), stringsAsFactors=FALSE)
qcew_bcp  <- read.csv(file.path(CONT2, "events_qcew_bcp_2025_h8.csv"), stringsAsFactors=FALSE)
qcew_mscz <- read.csv(file.path(CONT2, "events_qcew_mscz_2025_h8.csv"),stringsAsFactors=FALSE)

for (nm in c("cbp_bcp","cbp_mscz","qcew_bcp","qcew_mscz")) {
  df <- get(nm)
  df$year       <- as.integer(df$year)
  df$statefips  <- as.integer(df$statefips)
  df$pair_id_num <- as.numeric(df$pair_id_num)
  assign(nm, df)
}

cat("Row counts: CBP BCP", nrow(cbp_bcp), "MSCZ", nrow(cbp_mscz),
    "QCEW BCP", nrow(qcew_bcp), "MSCZ", nrow(qcew_mscz), "\n")

# Check available dif vars in each dataset
for (nm in c("cbp_bcp","cbp_mscz","qcew_bcp","qcew_mscz")) {
  df <- get(nm)
  difs <- grep("^lemp75_dif1[0-2]$", names(df), value=TRUE)
  cat(nm, "extended difs:", paste(difs, collapse=", "), "\n")
}

# Load h=0-5 results from cont3 for pooled summary
cat("\nLoading h=0-5 grid results from cont3...\n")
grid_h05 <- read.csv(file.path(CONT3, "grid_results.csv"), stringsAsFactors=FALSE)
cat("h=0-5 results: ", nrow(grid_h05), "rows\n")

# Dif-to-horizon mapping:
# dif4=h0, dif5=h1, dif6=h2, dif7=h3, dif8=h4, dif9=h5
# dif10=h6, dif11=h7, dif12=h8
h_to_dif <- function(h) h + 4

# Determine max supported horizon for each dataset
# (based on max dif available and non-NA counts in event rows)
max_h_supported <- list(
  cbp_bcp  = 8,
  cbp_mscz = 8,
  qcew_bcp = 7,  # confirmed: 0 events at h=8 for QCEW BCP
  qcew_mscz = 8
)

# Cell definitions: 32 cells = 4 designs × 2 weights × 2 windows × 2 covid
cells <- list(
  list(source="cbp", design="bcp",  df_name="cbp_bcp",   unit_col="pair_id_county", endy=2023),
  list(source="cbp", design="mscz", df_name="cbp_mscz",  unit_col="pair_id_czstate", endy=2023),
  list(source="qcew",design="bcp",  df_name="qcew_bcp",  unit_col="pair_id_county", endy=2025),
  list(source="qcew",design="mscz", df_name="qcew_mscz", unit_col="pair_id_czstate", endy=2025)
)

run_lpdid_h <- function(df, cell_id, weighted, ex_covid, h, unit_col) {
  dif_num     <- h_to_dif(h)
  outcome_col <- paste0("lemp75_dif", dif_num)
  inst_col    <- paste0("lmw_dif",    dif_num)

  if (!(outcome_col %in% names(df))) {
    return(list(beta=NA_real_, se=NA_real_, n=NA_integer_, n_events=NA_integer_,
                blocker=paste("column", outcome_col, "not found in dataset")))
  }

  # Filter to obs where outcome dif is defined (varying-window for h=6-8)
  df_use <- df %>% filter(!is.na(.data[[outcome_col]]))

  # COVID exclusion
  if (ex_covid) df_use <- df_use %>% filter(!year %in% c(2020, 2021))

  if (nrow(df_use) < 10) {
    return(list(beta=NA_real_, se=NA_real_, n=nrow(df_use), n_events=NA_integer_,
                blocker=paste("n <10:", nrow(df_use), "obs")))
  }

  n_events <- sum(df_use$event_combined == 1, na.rm=TRUE)
  if (n_events < 2) {
    return(list(beta=NA_real_, se=NA_real_, n=nrow(df_use), n_events=n_events,
                blocker=paste("n_events <2:", n_events, "event-obs for h=", h)))
  }

  # Population weight
  if (weighted && "pop" %in% names(df_use)) {
    df_use$weight <- df_use$pop
    df_use$weight[is.na(df_use$weight) | df_use$weight <= 0] <- 1
    wtarg <- ~ weight
  } else {
    wtarg <- NULL
  }

  form <- as.formula(paste0(outcome_col, " ~ ", inst_col, " | pair_id_num^year"))
  tryCatch({
    if (!is.null(wtarg)) {
      fit <- feols(form, data=df_use, cluster=~statefips, weights=wtarg,
                   warn=FALSE, notes=FALSE)
    } else {
      fit <- feols(form, data=df_use, cluster=~statefips,
                   warn=FALSE, notes=FALSE)
    }
    beta <- coef(fit)[inst_col]
    se   <- se(fit)[inst_col]
    list(beta=beta, se=se, n=nrow(df_use), n_events=n_events, blocker=NA_character_)
  }, error=function(e) {
    list(beta=NA_real_, se=NA_real_, n=nrow(df_use), n_events=n_events,
         blocker=paste("feols error:", conditionMessage(e)))
  })
}

cat("\nRunning LP-DiD for h=6, 7, 8 — 32 cells...\n")

all_rows <- list()

for (cell in cells) {
  df0 <- get(cell$df_name)
  src <- cell$source; des <- cell$design
  max_h <- max_h_supported[[cell$df_name]]

  for (wtd in c(FALSE, TRUE)) {
    wt_lbl <- if (wtd) "wtd" else "unwtd"
    for (full_win in c(TRUE, FALSE)) {
      win_lbl <- if (full_win) "full" else "vary"
      for (excovid in c(FALSE, TRUE)) {
        cov_lbl <- if (excovid) "exCOVID" else "allYrs"
        cell_key <- paste(src, des, wt_lbl, win_lbl, cov_lbl, sep="_")

        # For h>5, full-window == varying-window (same filter)
        # So full and vary produce identical results; still report both for completeness
        for (h in 6:8) {
          if (h > max_h) {
            # Structural blocker (not enough post-window in data)
            all_rows[[length(all_rows)+1]] <- data.frame(
              cell_id  = cell_key,
              source   = src,
              design   = des,
              weighted = wtd,
              full_window = full_win,
              ex_covid = excovid,
              h = h,
              beta = NA_real_,
              se = NA_real_,
              ci95_lo = NA_real_,
              ci95_hi = NA_real_,
              n_obs = NA_integer_,
              n_events = NA_integer_,
              blocker = paste0("BLOCKER: 0 event-obs support h=", h,
                               " in ", toupper(src), "-", toupper(des),
                               " with endy=", cell$endy),
              stringsAsFactors=FALSE
            )
            next
          }

          res <- run_lpdid_h(df0, cell_key, wtd, excovid, h, cell$unit_col)

          if (!is.na(res$blocker)) {
            blocker_str <- res$blocker
            beta_val    <- NA_real_
            se_val      <- NA_real_
            ci_lo       <- NA_real_
            ci_hi       <- NA_real_
          } else {
            blocker_str <- ""
            beta_val    <- res$beta
            se_val      <- res$se
            ci_lo       <- res$beta - 1.96 * res$se
            ci_hi       <- res$beta + 1.96 * res$se
          }

          all_rows[[length(all_rows)+1]] <- data.frame(
            cell_id  = cell_key,
            source   = src,
            design   = des,
            weighted = wtd,
            full_window = full_win,
            ex_covid = excovid,
            h = h,
            beta     = beta_val,
            se       = se_val,
            ci95_lo  = ci_lo,
            ci95_hi  = ci_hi,
            n_obs    = if (!is.na(res$n)) res$n else NA_integer_,
            n_events = if (!is.null(res$n_events) && !is.na(res$n_events)) res$n_events else NA_integer_,
            blocker  = blocker_str,
            stringsAsFactors=FALSE
          )

          if (!nchar(blocker_str)) {
            cat("  ", cell_key, "h=", h, ": beta=", round(beta_val, 4),
                "se=", round(se_val, 4), "n_events=", res$n_events, "\n")
          } else {
            cat("  ", cell_key, "h=", h, ": BLOCKER:", blocker_str, "\n")
          }
        }
      }
    }
  }
}

grid_h68 <- do.call(rbind, all_rows)
cat("\nTotal rows in grid_results_h68:", nrow(grid_h68), "\n")

# Schema: same as grid_results.csv from 001, but limited to h=6-8
write.csv(grid_h68, file.path(OUT, "grid_results_h68.csv"), row.names=FALSE)
cat("Saved grid_results_h68.csv\n")

# ============================================================
# grid_pooled_summary_h08.csv:
# 32 rows, one per cell, pooled over the full SUPPORTED range h=0..max_h
# Combine h=0-5 from cont3 with h=6-8 from above
# ============================================================
cat("\nBuilding grid_pooled_summary_h08.csv...\n")

# From cont3 h=0-5 results, keep only the cells we need
# and stack with h=6-8 results
grid_h05_sel <- grid_h05 %>%
  select(cell_id, h=h, beta=coef, se, ci95_lo, ci95_hi, n_obs, n_clusters, source, design, weighted, full_window, ex_covid) %>%
  filter(h <= 5)

grid_h68_ok <- grid_h68 %>%
  filter(blocker == "") %>%
  select(cell_id, h, beta, se, ci95_lo, ci95_hi, n_obs, n_events)

# Combine all horizons for each cell
# First build the 32-cell x horizon mapping for supported horizons
cell_ids <- unique(grid_h68$cell_id)

pooled_rows <- list()
for (cid in cell_ids) {
  # Get h=0-5 for this cell
  h05_row <- grid_h05_sel %>% filter(cell_id == cid)
  if (nrow(h05_row) == 0) next

  h68_ok <- grid_h68_ok %>% filter(cell_id == cid)

  all_h <- bind_rows(
    h05_row %>% select(h, beta),
    h68_ok %>% select(h, beta)
  )

  if (nrow(all_h) == 0) next

  h_range_str <- paste0(min(all_h$h), "-", max(all_h$h))
  n_h <- nrow(all_h)
  pooled_coef <- mean(all_h$beta, na.rm=TRUE)
  h0_row <- h05_row %>% filter(h==0)
  h_max_row <- all_h[which.max(all_h$h), ]

  # Weight profile note: same as 001's pooled (simple mean over supported horizons)
  meta <- h05_row %>% slice(1)
  pooled_rows[[length(pooled_rows)+1]] <- data.frame(
    cell_id     = cid,
    source      = meta$source,
    design      = meta$design,
    weighted    = meta$weighted,
    full_window = meta$full_window,
    ex_covid    = meta$ex_covid,
    h_min       = min(all_h$h),
    h_max       = max(all_h$h),
    h_range     = h_range_str,
    n_horizons  = n_h,
    pooled_coef_h0max = pooled_coef,
    beta_h0     = if (nrow(h0_row)>0) h0_row$beta else NA_real_,
    beta_hmax   = h_max_row$beta,
    weight_method = "simple_mean_over_supported_horizons",
    stringsAsFactors=FALSE
  )
}

grid_pooled_h08 <- do.call(rbind, pooled_rows)
cat("Pooled summary rows:", nrow(grid_pooled_h08), "\n")
write.csv(grid_pooled_h08, file.path(OUT, "grid_pooled_summary_h08.csv"), row.names=FALSE)
cat("Saved grid_pooled_summary_h08.csv\n")

# ============================================================
# Print summary table
# ============================================================
cat("\n=== h=6-8 Summary (non-blocked, unwtd, allYrs) ===\n")
cat("--- vary window ---\n")
print(grid_h68 %>%
  filter(blocker == "", !weighted, !ex_covid, !full_window) %>%
  select(cell_id, h, beta, se, n_obs, n_events) %>%
  arrange(cell_id, h),
  n=50)

cat("\n=== BLOCKERS ===\n")
print(grid_h68 %>% filter(blocker != "") %>%
  filter(!weighted, !ex_covid, !full_window) %>%
  select(cell_id, h, blocker))

cat("\n=== DONE: 01_lpdid_h68_full_grid.R ===\n")
