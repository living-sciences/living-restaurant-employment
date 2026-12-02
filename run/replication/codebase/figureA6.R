#!/usr/bin/env Rscript
# Port of figureA6.do — CBP 20-industry extended pre-period event study
# Panels: A/B = log MW, C/D = log earnings, E/F = log employment rate
# MSCZ pairs (n_dif=17) and BCP pairs (n_dif=18)
suppressPackageStartupMessages({
  library(haven); library(dplyr); library(tidyr); library(readxl)
  library(fixest); library(ggplot2); library(gridExtra)
})

CLEAN <- "/workspace/repo/DRBS/data/clean"
RAW   <- "/workspace/repo/DRBS/data/raw"
OUT_F <- "/workspace/output/replication/codebase/JNRRes/out/figures"
dir.create(OUT_F, recursive=TRUE, showWarnings=FALSE)

# ============================================================
# External data
# ============================================================
vz  <- read_dta(file.path(RAW,"other/mw_state_annual_vz.dta")) %>%
  select(statefips, year, max_mw, max_fed_mw) %>%
  mutate(statefips = as.double(statefips))

idx <- read_excel(file.path(RAW,"other/indexed_mw.xlsx")) %>%
  mutate(statefips = as.double(statefips))

# Federal MW lookup for all years 1985-2016
fed_lookup <- vz %>%
  filter(year %in% 1985:2016) %>%
  distinct(year, max_fed_mw) %>%
  arrange(year)

# ============================================================
# Load base data
# ============================================================
mscz0 <- read_dta(file.path(CLEAN,"cbp/mscz_sample.dta")) %>%
  mutate(lepop75 = log(emp75 / pop), statefips = as.double(statefips))
bcp0  <- read_dta(file.path(CLEAN,"cbp/bcp_sample.dta"))  %>%
  mutate(lepop75 = log(emp75 / pop), statefips = as.double(statefips))

EXCL <- c(1990L,1991L,1996L,1997L,2007L,2008L,2009L)

# ============================================================
# process_frame: add 1985-1989, balance panel, merge MW data,
#                create event variables and clean_control
# ============================================================
process_frame <- function(d, unit_col) {

  cat(sprintf("  balancing panel for %s ...\n", unit_col))

  # --- Add 1985-1989 skeleton rows and balance ---
  units_vec <- unique(d[[unit_col]])
  pre_df    <- expand.grid(tmp = units_vec, year = 1985:1989, stringsAsFactors = FALSE)
  names(pre_df)[1] <- unit_col
  d <- bind_rows(d, pre_df) %>%
    complete(!!sym(unit_col), year = 1985:2016) %>%
    filter(!is.na(!!sym(unit_col)))

  # --- Fill panel identifiers within unit ---
  d <- d %>%
    group_by(!!sym(unit_col)) %>%
    arrange(year) %>%
    fill(statefips,   .direction = "downup") %>%
    fill(pair_id_num, .direction = "downup") %>%
    ungroup()

  # --- Fill fed_mw from lookup (constant per year) ---
  d <- d %>%
    left_join(fed_lookup %>% rename(fed_mw2 = max_fed_mw), by = "year") %>%
    mutate(fed_mw = fed_mw2) %>%
    select(-fed_mw2)

  # --- VZ merge: replace mw with max_mw ---
  d <- d %>%
    left_join(vz %>% select(statefips, year, max_mw), by = c("statefips","year")) %>%
    mutate(mw  = max_mw,
           lmw = log(mw)) %>%
    select(-max_mw) %>%
    arrange(!!sym(unit_col), year)

  # --- Indexed MW ---
  d <- d %>%
    left_join(idx %>% select(statefips, index_start), by = "statefips") %>%
    mutate(indexed_mw = !is.na(index_start) & year >= index_start)

  cat(sprintf("  computing events for %s ...\n", unit_col))

  # --- Lags/leads needed for event detection ---
  d <- d %>%
    group_by(!!sym(unit_col)) %>%
    arrange(year) %>%
    mutate(
      lag1_mw          = lag(mw, 1),
      lag2_mw          = lag(mw, 2),
      lag1_indexed_mw  = lag(indexed_mw, 1),
      lag1_year        = lag(year, 1)
    ) %>%
    ungroup()

  # initial_event
  d$initial_event <- with(d,
    !is.na(lag1_mw) & mw >= 1.05 * lag1_mw &
    mw >= lag1_mw + 0.25 &
    !is.na(fed_mw) & mw > fed_mw
  )

  # admissible_event
  d$admissible_event <- d$initial_event & !d$year %in% EXCL

  # event_combined: admissible and no admissible in prior 3 years
  d <- d %>%
    group_by(!!sym(unit_col)) %>%
    arrange(year) %>%
    mutate(
      lag1_adm = lag(admissible_event, 1),
      lag2_adm = lag(admissible_event, 2),
      lag3_adm = lag(admissible_event, 3)
    ) %>%
    ungroup()

  d$event_combined <- with(d,
    admissible_event &
    (is.na(lag1_adm) | !lag1_adm) &
    (is.na(lag2_adm) | !lag2_adm) &
    (is.na(lag3_adm) | !lag3_adm)
  )
  d$event_combined[is.na(d$event_combined)] <- FALSE

  # check1: event preceded by rising MW in prior year
  d <- d %>%
    group_by(!!sym(unit_col)) %>%
    arrange(year) %>%
    mutate(
      check1 = event_combined &
        !is.na(lag1_mw) & !is.na(lag2_mw) & lag1_mw > lag2_mw &
        !is.na(lag1_year) & !lag1_year %in% EXCL &
        !is.na(lag1_indexed_mw) & !lag1_indexed_mw,
      lead_check1 = lead(check1, 1)
    ) %>%
    ungroup()

  d$event_combined[d$check1]                               <- FALSE
  d$event_combined[!is.na(d$lead_check1) & d$lead_check1] <- TRUE
  d$check1[!is.na(d$lead_check1) & d$lead_check1]         <- TRUE

  # check2: same condition applied again after check1 adjustment
  d <- d %>%
    group_by(!!sym(unit_col)) %>%
    arrange(year) %>%
    mutate(
      check2 = event_combined & check1 &
        !is.na(lag1_mw) & !is.na(lag2_mw) & lag1_mw > lag2_mw &
        !is.na(lag1_year) & !lag1_year %in% EXCL &
        !is.na(lag1_indexed_mw) & !lag1_indexed_mw,
      lead_check2 = lead(check2, 1)
    ) %>%
    ungroup()

  d$event_combined[d$check2]                               <- FALSE
  d$event_combined[!is.na(d$lead_check2) & d$lead_check2] <- TRUE

  # manual fixes
  d$event_combined[d$year == 2015L & d$statefips == 50] <- TRUE
  d$event_combined[d$statefips == 41L & d$year == 2003L] <- FALSE
  d$event_combined[d$statefips == 44L & d$year == 2004L] <- FALSE

  # --- mw_increase and clean_control ---
  d <- d %>%
    group_by(!!sym(unit_col)) %>%
    arrange(year) %>%
    mutate(
      mw_increase = !is.na(lag1_mw) & mw > lag1_mw & !is.na(fed_mw) & mw > fed_mw,
      lag1_mwi  = lag(mw_increase, 1),
      lag2_mwi  = lag(mw_increase, 2),
      lag3_mwi  = lag(mw_increase, 3),
      lead1_mwi = lead(mw_increase, 1),
      lead2_mwi = lead(mw_increase, 2),
      lead3_mwi = lead(mw_increase, 3),
      lead4_mwi = lead(mw_increase, 4),
      lead5_mwi = lead(mw_increase, 5)
    ) %>%
    ungroup()

  # no(x): TRUE iff x is known FALSE (NA treated as TRUE i.e. excludes from clean control)
  no <- function(x) !is.na(x) & !x

  d$clean_control <- 0L

  d$clean_control[d$year %in% c(1995L,2006L,2016L) &
    no(d$mw_increase) & no(d$lag1_mwi) & no(d$lag2_mwi) & no(d$lag3_mwi)] <- 1L

  d$clean_control[d$year %in% c(1994L,2005L,2015L) &
    no(d$mw_increase) & no(d$lag1_mwi) & no(d$lag2_mwi) & no(d$lag3_mwi) &
    no(d$lead1_mwi)] <- 1L

  d$clean_control[d$year %in% c(1993L,2004L,2014L) &
    no(d$mw_increase) & no(d$lag1_mwi) & no(d$lag2_mwi) & no(d$lag3_mwi) &
    no(d$lead1_mwi) & no(d$lead2_mwi)] <- 1L

  d$clean_control[d$year %in% c(1992L,2003L,2013L) &
    no(d$mw_increase) & no(d$lag1_mwi) & no(d$lag2_mwi) & no(d$lag3_mwi) &
    no(d$lead1_mwi) & no(d$lead2_mwi) & no(d$lead3_mwi)] <- 1L

  d$clean_control[d$year %in% c(2002L,2012L) &
    no(d$mw_increase) & no(d$lag1_mwi) & no(d$lag2_mwi) & no(d$lag3_mwi) &
    no(d$lead1_mwi) & no(d$lead2_mwi) & no(d$lead3_mwi) & no(d$lead4_mwi)] <- 1L

  d$clean_control[(d$year %in% 1998:2001 | d$year %in% 2010:2011) &
    no(d$mw_increase) & no(d$lag1_mwi) & no(d$lag2_mwi) & no(d$lag3_mwi) &
    no(d$lead1_mwi) & no(d$lead2_mwi) & no(d$lead3_mwi) & no(d$lead4_mwi) &
    no(d$lead5_mwi)] <- 1L

  d
}

# ============================================================
# add_fig2_vars: create extended dif1-N for the 3 regression variables
# ============================================================
add_fig2_vars <- function(d, unit_col, reg_vars = c("lepop75","learn75","lmw")) {

  d <- d %>% arrange(!!sym(unit_col), year)

  for (vname in reg_vars) {
    cat(sprintf("    %s ...\n", vname))

    # Pre/post lags within unit
    d <- d %>%
      group_by(!!sym(unit_col)) %>%
      mutate(
        .pre1  = lag(.data[[vname]], 1),
        .pre2  = lag(.data[[vname]], 2),
        .pre3  = lag(.data[[vname]], 3),
        .post1 = lead(.data[[vname]], 1),
        .post2 = lead(.data[[vname]], 2),
        .post3 = lead(.data[[vname]], 3),
        .post4 = lead(.data[[vname]], 4),
        .post5 = lead(.data[[vname]], 5)
      ) %>%
      ungroup()

    # Standard difs relative to pre1 (h-3 to h+5)
    std <- data.frame(
      d1 = d$.pre3  - d$.pre1,  # h-3
      d2 = d$.pre2  - d$.pre1,  # h-2
      d3 = d$.pre1  - d$.pre1,  # h-1 (omitted, =0)
      d4 = d[[vname]] - d$.pre1, # h0
      d5 = d$.post1 - d$.pre1,
      d6 = d$.post2 - d$.pre1,
      d7 = d$.post3 - d$.pre1,
      d8 = d$.post4 - d$.pre1,
      d9 = d$.post5 - d$.pre1
    )

    # Apply missing restrictions (calendar-year exclusions)
    for (k in 1:9) std[d$year %in% EXCL, k] <- NA_real_
    std$d9[d$year %in% 1992:1995 | d$year %in% 2002:2006 | d$year %in% 2012:2016] <- NA_real_
    std$d8[d$year %in% 1992:1995 | d$year %in% 2003:2006 | d$year %in% 2013:2016] <- NA_real_
    std$d7[d$year %in% 1993:1995 | d$year %in% 2004:2006 | d$year %in% 2014:2016] <- NA_real_
    std$d6[d$year %in% 1994:1995 | d$year %in% 2005:2006 | d$year %in% 2015:2016] <- NA_real_
    std$d5[d$year %in% c(1995L, 2006L, 2016L)] <- NA_real_

    # Long pre-period: propagate value at historical year j to all rows within unit
    for (j in 1990:1998) {
      longpre <- d %>%
        group_by(!!sym(unit_col)) %>%
        mutate(.lp = mean(.data[[vname]][year == j], na.rm = TRUE)) %>%
        ungroup() %>%
        pull(.lp)
      longpre[d$year %in% EXCL] <- NA_real_
      longpre[is.nan(longpre)] <- NA_real_
      # dif_k = longpre_j - pre1  where k = j - 1989
      k <- j - 1989L
      dif_col <- paste0(vname, "_dif", k)
      d[[dif_col]] <- longpre - d$.pre1
    }

    # Extended difs 10-18: standard difs 1-9
    for (k in 1:9) {
      dif_col <- paste0(vname, "_dif", k + 9L)
      d[[dif_col]] <- std[[paste0("d", k)]]
    }

    # Drop temp columns
    d <- d %>% select(-starts_with(".pre"), -starts_with(".post"))
  }

  d
}

# ============================================================
# Run event-study regressions on a fig2 frame
# Returns a list of data frames, one per variable
# ============================================================
run_fig2_regs <- function(d, unit_col, reg_vars, n_dif) {

  # control_total filter: keep pair-years with exactly 1 clean control unit
  d <- d %>%
    group_by(pair_id_num, year) %>%
    mutate(control_total = sum(clean_control, na.rm = TRUE)) %>%
    ungroup() %>%
    filter(control_total == 1L)

  # Apply historical dif restrictions
  for (vname in reg_vars) {
    dif9 <- paste0(vname, "_dif9")
    dif8 <- paste0(vname, "_dif8")
    d[[dif9]][d$year <= 2001L] <- NA_real_
    d[[dif8]][d$year <= 2000L] <- NA_real_
  }

  # Subset to event/clean-control observations
  dsub <- d %>%
    filter(event_combined == 1L | clean_control == 1L) %>%
    mutate(event_combined = as.integer(event_combined),
           pair_id_num_f  = factor(pair_id_num),
           year_f         = factor(year))

  results <- list()
  for (vname in reg_vars) {
    cat(sprintf("    regressing %s (%d difs)...\n", vname, n_dif))
    coefs <- lo95 <- hi95 <- rep(NA_real_, n_dif)
    for (i in 1:n_dif) {
      dcol <- paste0(vname, "_dif", i)
      if (!dcol %in% names(dsub)) next
      ok   <- !is.na(dsub[[dcol]])
      if (sum(ok) < 10L) next
      fit  <- tryCatch(
        feols(as.formula(paste0(dcol, " ~ event_combined | pair_id_num_f^year_f")),
              data    = dsub[ok, ],
              cluster = ~statefips,
              warn    = FALSE,
              notes   = FALSE),
        error = function(e) NULL
      )
      if (is.null(fit)) next
      ct <- coeftable(fit)
      if (!"event_combined" %in% rownames(ct)) next
      coefs[i] <- ct["event_combined", "Estimate"]
      se_i     <- ct["event_combined", "Std. Error"]
      lo95[i]  <- coefs[i] - 1.96 * se_i
      hi95[i]  <- coefs[i] + 1.96 * se_i
    }

    # Build result table: insert NA gap row after position 9
    gap <- rep(NA_real_, 1)
    coefs_full <- c(coefs[1:9],     gap, coefs[10:n_dif])
    lo95_full  <- c(lo95[1:9],      gap, lo95[10:n_dif])
    hi95_full  <- c(hi95[1:9],      gap, hi95[10:n_dif])

    # Set missing CI bounds to 0 for non-gap rows (matching Stata)
    idx_finite <- !is.na(coefs_full)
    lo95_full[idx_finite & is.na(lo95_full)] <- 0
    hi95_full[idx_finite & is.na(hi95_full)] <- 0

    n_total <- n_dif + 1L
    et      <- seq_len(n_total) - 14L  # eventtime = _n - 14

    results[[vname]] <- data.frame(
      var       = vname,
      row       = seq_len(n_total),
      eventtime = et,
      coef      = coefs_full,
      lo95      = lo95_full,
      hi95      = hi95_full
    )
  }
  bind_rows(results)
}

# ============================================================
# Figure panel
# ============================================================
make_fig2_panel <- function(df, title_txt, ytitle_txt, max_et = 5L) {

  df_plot <- df %>% filter(!is.na(coef))

  df_std  <- df_plot %>% filter(eventtime >= -3L)
  df_hist <- df_plot %>% filter(eventtime <  -3L)

  # Bridge endpoints: last 1990s estimate (et=-5) → first standard estimate (et=-3)
  last90  <- df[df$eventtime == -5L, "coef"]
  first_e <- df[df$eventtime == -3L, "coef"]

  p <- ggplot(df_plot, aes(x = eventtime, y = coef)) +
    geom_hline(yintercept = 0, linetype = "dashed", linewidth = 0.4) +
    # Historical pre-period (faded)
    geom_errorbar(data = df_hist,
                  aes(ymin = lo95, ymax = hi95),
                  width = 0.2, color = "#7898CC", na.rm = TRUE) +
    geom_line(data   = df_hist, color = "#7898CC") +
    geom_point(data  = df_hist, shape = 21, fill = "white", color = "#7898CC", size = 1.5) +
    # Standard event window (full blue)
    geom_errorbar(data = df_std,
                  aes(ymin = lo95, ymax = hi95),
                  width = 0.2, color = "#4472C4", alpha = 0.5, na.rm = TRUE) +
    geom_line(data   = df_std, color = "#4472C4") +
    geom_point(data  = df_std, shape = 21, fill = "white", color = "#4472C4", size = 1.5) +
    labs(title = title_txt, x = NULL, y = ytitle_txt) +
    theme_bw(base_size = 8) +
    theme(plot.title = element_text(size = 7, face = "bold"))

  # Add bridge line if both endpoints are non-NA
  if (length(last90) == 1 && length(first_e) == 1 &&
      !is.na(last90)  && !is.na(first_e)) {
    bridge <- data.frame(x = c(-5, -3), y = c(last90, first_e))
    p <- p + geom_line(data = bridge, aes(x = x, y = y),
                       color = "#7898CC", linetype = "dashed", inherit.aes = FALSE)
  }

  # X-axis ticks/labels matching Stata xlabel
  x_breaks <- c(-13L, -11L, -9L, -7L, -5L, -3L:max_et)
  x_labels <- c("1990","1992","1994","1996","1998",
                 as.character(-3L:max_et))
  p + scale_x_continuous(breaks = x_breaks, labels = x_labels)
}

# ============================================================
# Main pipeline
# ============================================================
cat("Processing MSCZ frame...\n")
mscz_proc <- process_frame(mscz0, "pair_id_czstate")

cat("Processing BCP frame...\n")
bcp_proc  <- process_frame(bcp0,  "pair_id_county")

REG_VARS <- c("lepop75","learn75","lmw")

cat("Creating MSCZ fig2 variables...\n")
mscz_fig2 <- add_fig2_vars(mscz_proc, "pair_id_czstate", REG_VARS) %>%
  filter(year >= 2000L)

cat("Creating BCP fig2 variables...\n")
bcp_fig2  <- add_fig2_vars(bcp_proc,  "pair_id_county",  REG_VARS) %>%
  filter(year >= 2000L)

cat("Running MSCZ fig2 regressions (n_dif=17)...\n")
mscz_res <- run_fig2_regs(mscz_fig2, "pair_id_czstate", REG_VARS, n_dif = 17L)

cat("Running BCP fig2 regressions (n_dif=18)...\n")
bcp_res  <- run_fig2_regs(bcp_fig2,  "pair_id_county",  REG_VARS, n_dif = 18L)

# ============================================================
# Combine and save CSV
# ============================================================
all_res <- bind_rows(
  mscz_res %>% mutate(sample = "mscz"),
  bcp_res  %>% mutate(sample = "bcp")
)
write.csv(all_res,
          file.path(OUT_F, "figureA6_data.csv"),
          row.names = FALSE)
cat("Written figureA6_data.csv\n")

# ============================================================
# Build figure: 3 rows × 2 cols
# Row 1: lmw (A=mscz, B=bcp)
# Row 2: learn75 (C=mscz, D=bcp)
# Row 3: lepop75 (E=mscz, F=bcp)
# ============================================================
get_panel <- function(res, var, sample_lbl, panel_lbl, ytitle, max_et) {
  df <- res[res$sample == sample_lbl & res$var == var, ]
  make_fig2_panel(df, panel_lbl, ytitle, max_et)
}

max_et_mscz <- 4L   # 17 difs → et goes to 4
max_et_bcp  <- 5L   # 18 difs → et goes to 5

panels <- list(
  get_panel(all_res,"lmw",    "mscz","A. Log Minimum Wage (MSCZ pairs sample)",      "Change in\nlog minimum wage",     max_et_mscz),
  get_panel(all_res,"lmw",    "bcp", "B. Log Minimum Wage (BC pairs sample)",         "Change in\nlog minimum wage",     max_et_bcp),
  get_panel(all_res,"learn75","mscz","C. Log Earnings (MSCZ pairs sample)",           "Change in\nlog earnings",         max_et_mscz),
  get_panel(all_res,"learn75","bcp", "D. Log Earnings (BC pairs sample)",             "Change in\nlog earnings",         max_et_bcp),
  get_panel(all_res,"lepop75","mscz","E. Log Employment Rate (MSCZ pairs sample)",    "Change in\nlog employment rate",  max_et_mscz),
  get_panel(all_res,"lepop75","bcp", "F. Log Employment Rate (BC pairs sample)",      "Change in\nlog employment rate",  max_et_bcp)
)

pdf(file.path(OUT_F,"figureA6.pdf"), width=11, height=9)
grid.arrange(grobs=panels, nrow=3L, ncol=2L)
dev.off()
cat("Written figureA6.pdf\n")
