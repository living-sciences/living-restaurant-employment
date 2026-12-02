#!/usr/bin/env Rscript
# C5 corrective:
# 5a: J-flag exclusion extended to all 8 CBP cells (fix reported value: 0.016 not <0.001)
# 5b: Note that existing triple overlap is two-way; published-CBP arm built from staged data

suppressPackageStartupMessages({
  library(fixest); library(dplyr); library(tidyr)
})

WS  <- "/workspace/eval/followup/006-002-gate-conformance"
OUT <- file.path(WS, "results")
DATA <- "/workspace/eval/followup/001-001-living-update/workspace/data"

cat("Loading CBP event datasets (h8 construction)...\n")
cbp_bcp  <- read.csv(file.path(OUT, "events_cbp_bcp_2023.csv"), stringsAsFactors=FALSE)
cbp_mscz <- read.csv(file.path(OUT, "events_cbp_mscz_2023.csv"), stringsAsFactors=FALSE)
for (nm in c("cbp_bcp","cbp_mscz")) {
  df <- get(nm)
  df$year <- as.integer(df$year)
  df$statefips <- as.integer(df$statefips)
  df$pair_id_num <- as.numeric(df$pair_id_num)
  assign(nm, df)
}

# Load CBP raw panel for noise flags
cat("Loading CBP panel for noise flags...\n")
cbp_panel <- read.csv(file.path(DATA, "cbp_county_restaurant_1990_2023.csv"), stringsAsFactors=FALSE)
cbp_panel$county_fips <- as.integer(cbp_panel$county_fips)
cbp_panel$year <- as.integer(cbp_panel$year)

run_lpdid_simple <- function(df, label, h=0, unit_var="pair_id_county") {
  dif_num <- h + 4
  y_var <- paste0("lemp75_dif", dif_num)
  x_var <- paste0("lmw_dif",    dif_num)
  if (!y_var %in% names(df) || !x_var %in% names(df)) return(NULL)
  df <- df %>% filter(!is.na(.data[[y_var]]), !is.na(.data[[x_var]]),
                       !is.na(pair_id_num), !is.na(year))
  if (nrow(df) < 50) return(data.frame(label=label, h=h, beta=NA, se=NA, n=NA,
                                        ci95_lo=NA, ci95_hi=NA))
  tryCatch({
    fit <- feols(as.formula(paste0(y_var, " ~ ", x_var, " | pair_id_num^year")),
                 data=df, cluster=~statefips, warn=FALSE, notes=FALSE)
    beta <- coef(fit)[x_var]; se_v <- se(fit, cluster=~statefips)[x_var]
    data.frame(label=label, h=h, beta=beta, se=se_v, n=nobs(fit),
               ci95_lo=beta-1.96*se_v, ci95_hi=beta+1.96*se_v)
  }, error=function(e) data.frame(label=label, h=h, beta=NA, se=NA, n=NA,
                                   ci95_lo=NA, ci95_hi=NA))
}

merge_j_flags <- function(df, panel, source_col="county") {
  if (!"noise_flag" %in% names(df) || all(is.na(df$noise_flag[df$year >= 2017]))) {
    # merge from panel
    if (source_col %in% names(df)) {
      flag_lkp <- panel %>% filter(year >= 2017) %>%
        select(county_fips, year, noise_flag) %>%
        rename(!!source_col := county_fips)
      df <- df %>% left_join(flag_lkp, by=c(source_col, "year"), suffix=c("","_panel"))
      if ("noise_flag_panel" %in% names(df)) {
        df$noise_flag <- ifelse(is.na(df$noise_flag), df$noise_flag_panel, df$noise_flag)
      }
    }
  }
  df
}

excl_j_enforce_completeness <- function(df) {
  df_no_j <- df %>% filter(!(noise_flag=="J" & year >= 2017))
  # re-enforce pair completeness
  df_no_j %>%
    group_by(pair_id_num, year) %>%
    mutate(comp=n()) %>% ungroup() %>%
    filter(comp==2) %>% select(-comp)
}

# ============================================================
# 5a extended: all CBP cells
# ============================================================
cat("\n=== 5a extended: J-flag exclusion for all CBP cells ===\n")

cells_5a <- list(
  list(df_name="cbp_bcp",  label_base="CBP_BCP",  full_window=TRUE,  ex_covid=FALSE),
  list(df_name="cbp_bcp",  label_base="CBP_BCP",  full_window=FALSE, ex_covid=FALSE),
  list(df_name="cbp_bcp",  label_base="CBP_BCP",  full_window=TRUE,  ex_covid=TRUE),
  list(df_name="cbp_bcp",  label_base="CBP_BCP",  full_window=FALSE, ex_covid=TRUE),
  list(df_name="cbp_mscz", label_base="CBP_MSCZ", full_window=TRUE,  ex_covid=FALSE),
  list(df_name="cbp_mscz", label_base="CBP_MSCZ", full_window=FALSE, ex_covid=FALSE),
  list(df_name="cbp_mscz", label_base="CBP_MSCZ", full_window=TRUE,  ex_covid=TRUE),
  list(df_name="cbp_mscz", label_base="CBP_MSCZ", full_window=FALSE, ex_covid=TRUE)
)

results_5a <- list()
for (cell in cells_5a) {
  df <- get(cell$df_name)
  if (cell$df_name == "cbp_bcp") {
    df <- merge_j_flags(df, cbp_panel, "county")
  } else {
    # MSCZ: czonestate level; use county for flag merge if available
    if ("county" %in% names(df))
      df <- merge_j_flags(df, cbp_panel, "county")
    else
      df$noise_flag <- NA_character_
  }
  if (cell$ex_covid) df <- df %>% filter(!year %in% c(2020,2021))
  if (cell$full_window) df <- df %>% filter(!is.na(lemp75_dif9))

  win_lbl <- ifelse(cell$full_window, "full", "vary")
  covid_lbl <- ifelse(cell$ex_covid, "exCOVID", "allYrs")
  base_lbl <- paste0(cell$label_base, "_", win_lbl, "_", covid_lbl)

  n_j <- sum(df$noise_flag=="J" & df$year >= 2017, na.rm=TRUE)
  cat(sprintf("  %s: n_J=%d\n", base_lbl, n_j))

  res_full <- bind_rows(lapply(0:5, function(h)
    run_lpdid_simple(df, paste0(base_lbl, "_all_flags"), h)))

  if (n_j > 0) {
    df_no_j <- excl_j_enforce_completeness(df)
    res_no_j <- bind_rows(lapply(0:5, function(h)
      run_lpdid_simple(df_no_j, paste0(base_lbl, "_excl_J"), h)))
    res_no_j$n_j_obs_removed <- n_j
  } else {
    res_no_j <- bind_rows(lapply(0:5, function(h)
      run_lpdid_simple(df, paste0(base_lbl, "_excl_J_noObs"), h)))
    res_no_j$n_j_obs_removed <- 0
  }
  res_full$n_j_obs_removed <- n_j
  results_5a[[base_lbl]] <- bind_rows(res_full, res_no_j)
}

item5a_ext <- bind_rows(results_5a)
item5a_ext$h0_change <- NA_real_
for (lbl in unique(gsub("_(all_flags|excl_J.*)", "", item5a_ext$label))) {
  all_h0 <- item5a_ext$beta[item5a_ext$label == paste0(lbl,"_all_flags") & item5a_ext$h==0]
  excl_h0 <- item5a_ext$beta[grepl(paste0("^",lbl,"_excl_J"), item5a_ext$label) & item5a_ext$h==0]
  if (length(all_h0)==1 && length(excl_h0)==1 && !is.na(all_h0) && !is.na(excl_h0)) {
    cat(sprintf("  h=0 change %s: %.4f → %.4f (Δ=%.4f)\n", lbl, all_h0, excl_h0, abs(all_h0-excl_h0)))
  }
}
write.csv(item5a_ext, file.path(OUT, "item5a_jflag_robustness_extended.csv"), row.names=FALSE)
cat("Saved item5a_jflag_robustness_extended.csv:", nrow(item5a_ext), "rows\n")

cat("\n=== DONE: 08_item5_corrected.R ===\n")
