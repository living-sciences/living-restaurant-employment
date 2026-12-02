#!/usr/bin/env Rscript
# Port of Stata scripts 2-6
suppressPackageStartupMessages({
  library(haven); library(dplyr); library(tidyr); library(readxl); library(zoo)
})

REPO    <- "/workspace/repo"
CLEAN_CBP  <- file.path(REPO, "DRBS/data/clean/cbp")
CLEAN_QCEW <- file.path(REPO, "DRBS/data/clean/qcew")
RAW_OTHER  <- file.path(REPO, "DRBS/data/raw/other")
OUT <- "/workspace/output/replication/codebase/JNRRes/out/intermediate_results"

# ---- helper: add lags and leads within panel group ----
add_lags_leads <- function(df, vars, n_lags, n_leads, grp) {
  df <- df %>% group_by(across(all_of(grp))) %>% arrange(year, .by_group=TRUE)
  for (v in vars) {
    for (i in seq_len(n_lags))  df <- df %>% mutate(!!paste0(v,"_L",i) := lag(.data[[v]],i))
    for (i in seq_len(n_leads)) df <- df %>% mutate(!!paste0(v,"_F",i) := lead(.data[[v]],i))
  }
  df %>% ungroup()
}

# ---- helper: create pooled post-period mean ----
post_mean <- function(df, var, endy) {
  if (endy == 2016) {
    g6r <- list(c(1998,2001),c(2010,2011)); g5 <- c(2002,2012)
    g4 <- c(1992,2003,2013); g3 <- c(1993,2004,2014)
    g2 <- c(1994,2005,2015); g1 <- c(1995,2006,2016)
  } else {
    g6r <- list(c(1998,2001),c(2010,2014)); g5 <- c(2002,2015)
    g4 <- c(1992,2003,2016); g3 <- c(1993,2004,2017)
    g2 <- c(1994,2005,2018); g1 <- c(1995,2006,2019)
  }
  in6 <- Reduce("|", lapply(g6r, function(r) df$year>=r[1] & df$year<=r[2]))
  v0 <- var; f1<-paste0(var,"_F1"); f2<-paste0(var,"_F2")
  f3<-paste0(var,"_F3"); f4<-paste0(var,"_F4"); f5<-paste0(var,"_F5")
  df %>% mutate(
    !!paste0(var,"_post") := case_when(
      in6                  ~ rowMeans(cbind(.data[[v0]],.data[[f1]],.data[[f2]],.data[[f3]],.data[[f4]],.data[[f5]]),na.rm=TRUE),
      year %in% g5         ~ rowMeans(cbind(.data[[v0]],.data[[f1]],.data[[f2]],.data[[f3]],.data[[f4]]),na.rm=TRUE),
      year %in% g4         ~ rowMeans(cbind(.data[[v0]],.data[[f1]],.data[[f2]],.data[[f3]]),na.rm=TRUE),
      year %in% g3         ~ rowMeans(cbind(.data[[v0]],.data[[f1]],.data[[f2]]),na.rm=TRUE),
      year %in% g2         ~ rowMeans(cbind(.data[[v0]],.data[[f1]]),na.rm=TRUE),
      year %in% g1         ~ .data[[v0]],
      TRUE                 ~ NA_real_
    )
  )
}

# ---- helper: max_lmw_dif ----
make_max_lmw_dif <- function(df, endy) {
  if (endy==2016) {
    g6r <- list(c(1998,2001),c(2010,2011)); g5 <- c(2002,2012)
    g4 <- c(1992,2003,2013); g3 <- c(1993,2004,2014)
    g2 <- c(1994,2005,2015); g1 <- c(1995,2006,2016)
  } else {
    g6r <- list(c(1998,2001),c(2010,2014)); g5 <- c(2002,2015)
    g4 <- c(1992,2003,2016); g3 <- c(1993,2004,2017)
    g2 <- c(1994,2005,2018); g1 <- c(1995,2006,2019)
  }
  in6 <- Reduce("|", lapply(g6r, function(r) df$year>=r[1] & df$year<=r[2]))
  df %>% mutate(
    max_lmw_dif = case_when(
      in6          ~ lmw_F5 - lmw_L1,
      year %in% g5 ~ lmw_F4 - lmw_L1,
      year %in% g4 ~ lmw_F3 - lmw_L1,
      year %in% g3 ~ lmw_F2 - lmw_L1,
      year %in% g2 ~ lmw_F1 - lmw_L1,
      year %in% g1 ~ lmw    - lmw_L1,
      TRUE         ~ NA_real_
    )
  )
}

# ---- helper: dif1-dif9 variables ----
make_difs <- function(df, vars, endy, extpre=FALSE) {
  gap <- c(1990,1991,1996,1997,2007,2008,2009)
  for (v in vars) {
    p1 <- paste0(v,"_L1")
    if (!extpre) {
      df <- df %>% mutate(
        !!paste0(v,"_dif1") := .data[[paste0(v,"_L3")]] - .data[[p1]],
        !!paste0(v,"_dif2") := .data[[paste0(v,"_L2")]] - .data[[p1]],
        !!paste0(v,"_dif3") := 0,
        !!paste0(v,"_dif4") := .data[[v]] - .data[[p1]],
        !!paste0(v,"_dif5") := .data[[paste0(v,"_F1")]] - .data[[p1]],
        !!paste0(v,"_dif6") := .data[[paste0(v,"_F2")]] - .data[[p1]],
        !!paste0(v,"_dif7") := .data[[paste0(v,"_F3")]] - .data[[p1]],
        !!paste0(v,"_dif8") := .data[[paste0(v,"_F4")]] - .data[[p1]],
        !!paste0(v,"_dif9") := .data[[paste0(v,"_F5")]] - .data[[p1]]
      )
      for (i in 1:9) df[[paste0(v,"_dif",i)]][df$year %in% gap] <- NA
      df[[paste0(v,"_dif9")]][df$year %in% c(1992:1995,2002:2006,seq(endy-4,endy))] <- NA
      df[[paste0(v,"_dif8")]][df$year %in% c(1992:1995,2003:2006,seq(endy-3,endy))] <- NA
      df[[paste0(v,"_dif7")]][df$year %in% c(1993:1995,2004:2006,seq(endy-2,endy))] <- NA
      df[[paste0(v,"_dif6")]][df$year %in% c(1994:1995,2005:2006,seq(endy-1,endy))] <- NA
      df[[paste0(v,"_dif5")]][df$year %in% c(1995,2006,endy)] <- NA
    } else {
      # extended pre: 14 horizons
      for (i in 8:1) {
        j <- 9-i
        lc <- paste0(v,"_L",i)
        df <- df %>% mutate(!!paste0(v,"_dif",j) := .data[[lc]] - .data[[p1]])
      }
      df <- df %>% mutate(
        !!paste0(v,"_dif9")  := .data[[v]] - .data[[p1]],
        !!paste0(v,"_dif10") := .data[[paste0(v,"_F1")]] - .data[[p1]],
        !!paste0(v,"_dif11") := .data[[paste0(v,"_F2")]] - .data[[p1]],
        !!paste0(v,"_dif12") := .data[[paste0(v,"_F3")]] - .data[[p1]],
        !!paste0(v,"_dif13") := .data[[paste0(v,"_F4")]] - .data[[p1]],
        !!paste0(v,"_dif14") := .data[[paste0(v,"_F5")]] - .data[[p1]]
      )
      for (i in 1:14) df[[paste0(v,"_dif",i)]][df$year %in% gap] <- NA
      df[[paste0(v,"_dif14")]][df$year %in% c(1992:1995,2002:2006,seq(endy-4,endy))] <- NA
      df[[paste0(v,"_dif13")]][df$year %in% c(1992:1995,2003:2006,seq(endy-3,endy))] <- NA
      df[[paste0(v,"_dif12")]][df$year %in% c(1993:1995,2004:2006,seq(endy-2,endy))] <- NA
      df[[paste0(v,"_dif11")]][df$year %in% c(1994:1995,2005:2006,seq(endy-1,endy))] <- NA
      df[[paste0(v,"_dif10")]][df$year %in% c(1995,2006,endy)] <- NA
    }
  }
  df
}

# ============================================================
# MAIN: create_event_dataset
# ============================================================
create_event_dataset <- function(df0, unit_var, emp_var, pre_start, endy,
                                  mw_vz, indexed_mw, is_qcew, extpre=FALSE) {

  df <- df0
  if (!"lepop75" %in% names(df))
    df$lepop75 <- log(df[[emp_var]] / df$pop)

  # --- carry identifier columns ---
  id_cols <- intersect(c("pair_id_num","czone","pair_id","czonestate","czstate",
                         "statename","stateabb","countypair","countypair_id",
                         "county","pair_id_county","bordersegment","pair_id_czstate"),
                       names(df))
  id_cols <- setdiff(id_cols, unit_var)  # exclude the grouping var itself

  unit_meta <- df %>%
    group_by(across(all_of(unit_var))) %>%
    summarise(
      statefips = first(na.omit(statefips)),
      across(all_of(id_cols), ~ first(na.omit(.))),
      .groups = "drop"
    )

  # --- create fully balanced panel (like Stata's fillin unit year) ---
  # Determine the max year in the original data or use endy
  max_yr <- max(df$year, na.rm = TRUE)
  all_years <- seq(pre_start, max_yr)

  # Build complete grid of (unit × year) and join with original data
  full_grid <- expand.grid(
    .unit = unique(df[[unit_var]]),
    year  = all_years,
    stringsAsFactors = FALSE
  ) %>% rename(!!unit_var := .unit)

  # Left join with original data (preserves all observations, fills NA for missing)
  df <- full_grid %>%
    left_join(df, by = c(unit_var, "year")) %>%
    arrange(.data[[unit_var]], year)

  # Fill metadata columns from observed rows within each unit
  for (col in c("statefips", id_cols)) {
    if (col %in% names(df)) {
      df <- df %>%
        group_by(across(all_of(unit_var))) %>%
        arrange(year, .by_group = TRUE) %>%
        mutate(!!col := first(na.omit(.data[[col]]))) %>%
        ungroup()
    }
  }

  # --- MW: for CBP replace all years with VZ max_mw; for QCEW fill pre-period only ---
  mw_vz_sel <- mw_vz %>% select(statefips, year, max_mw, max_fed_mw)
  df <- df %>% left_join(mw_vz_sel, by=c("statefips","year"))

  if (!is_qcew) {
    # CBP: replace all MW values with VZ
    df <- df %>% mutate(mw = max_mw, lmw = log(max_mw))
  } else {
    # QCEW: for pre-period rows (1987-1989) fill mw from VZ
    df <- df %>% mutate(
      mw  = ifelse(is.na(mw),  pmax(max_mw, max_fed_mw), mw),
      lmw = ifelse(is.na(lmw), log(pmax(max_mw, max_fed_mw)), lmw)
    )
  }
  df <- df %>% select(-max_mw, -max_fed_mw)

  # --- fill fed_mw ---
  # For QCEW: backward-fill pre-period (1987-1989) from 1990 value.
  # For CBP: leave fed_mw = NA for fillin-created rows — Stata's VZ merge only
  # updates `mw`, not `fed_mw`, so rows created by fillin retain fed_mw=NA.
  # In Stata, `mw > .` (missing) = FALSE, matching replace_na(..., 0L) in R.
  if ("fed_mw" %in% names(df)) {
    if (is_qcew) {
      df <- df %>%
        group_by(across(all_of(unit_var))) %>%
        arrange(year, .by_group=TRUE) %>%
        mutate(fed_mw = na.locf(fed_mw, na.rm=FALSE, fromLast=TRUE)) %>%
        ungroup()
    }
    # CBP: no fill — NA stays NA for fillin rows
  } else {
    df$fed_mw <- NA_real_
  }

  # --- indexed_mw ---
  df <- df %>%
    left_join(indexed_mw %>% select(statefips, index_start), by="statefips") %>%
    mutate(indexed_mw_flag = as.integer(!is.na(index_start) & year >= index_start),
           indexed_mw_flag = replace_na(indexed_mw_flag, 0L))

  # --- lags/leads ---
  ev_vars <- intersect(c("lemp75","learn75","lepop75","lmw","lpop",
                         "lemp_other","learn_other"), names(df))
  n_lags <- if (extpre) 8 else 3
  df <- add_lags_leads(df, ev_vars, n_lags, 5, unit_var)

  # also need mw lags (not log) for event detection
  df <- df %>%
    group_by(across(all_of(unit_var))) %>% arrange(year, .by_group=TRUE) %>%
    mutate(mw_L1=lag(mw,1), mw_L2=lag(mw,2),
           year_L1=lag(year,1), indexed_mw_L1=lag(indexed_mw_flag,1)) %>%
    ungroup() %>%
    mutate(indexed_mw_L1 = replace_na(indexed_mw_L1, 0L))

  # --- pooled post-period mean and _dif ---
  for (v in ev_vars) {
    df <- post_mean(df, v, endy)
    df[[paste0(v,"_dif")]] <- df[[paste0(v,"_post")]] - df[[paste0(v,"_L1")]]
  }
  df <- make_max_lmw_dif(df, endy)

  # --- event indicators ---
  gap_ev <- c(1990,1991,1996,1997,2007,2008,2009)
  if (is_qcew) {
    df <- df %>% mutate(
      initial_event = replace_na(as.integer(
        mw >= 1.05*mw_L1 & mw >= mw_L1+0.25 & mw > fed_mw & !year %in% c(1988,1989)
      ), 0L)
    )
  } else {
    df <- df %>% mutate(
      initial_event = replace_na(as.integer(
        mw >= 1.05*mw_L1 & mw >= mw_L1+0.25 & mw > fed_mw
      ), 0L)
    )
  }

  df <- df %>% mutate(
    admissible_event = as.integer(initial_event==1 & !year %in% gap_ev)
  )

  df <- df %>%
    group_by(across(all_of(unit_var))) %>% arrange(year, .by_group=TRUE) %>%
    mutate(ae_L1=lag(admissible_event,1), ae_L2=lag(admissible_event,2),
           ae_L3=lag(admissible_event,3)) %>%
    ungroup() %>%
    mutate(across(c(ae_L1,ae_L2,ae_L3), ~replace_na(.x,0L)),
           event_combined = as.integer(admissible_event==1 & ae_L1==0 & ae_L2==0 & ae_L3==0))

  # --- rolling-back ---
  df <- df %>%
    group_by(across(all_of(unit_var))) %>% arrange(year, .by_group=TRUE) %>%
    mutate(
      check1 = as.integer(event_combined==1 & !is.na(mw_L1) & !is.na(mw_L2) &
                            mw_L1>mw_L2 & !is.na(year_L1) & !year_L1 %in% gap_ev &
                            indexed_mw_L1==0),
      check1_F = lead(check1,1)
    ) %>% ungroup() %>%
    mutate(check1_F=replace_na(check1_F,0L),
           event_combined = case_when(check1==1 ~ 0L, check1_F==1 ~ 1L, TRUE~event_combined),
           check1 = case_when(check1_F==1 ~ 1L, TRUE~check1))

  df <- df %>%
    group_by(across(all_of(unit_var))) %>% arrange(year, .by_group=TRUE) %>%
    mutate(
      check2 = as.integer(event_combined==1 & check1==1 & !is.na(mw_L1) & !is.na(mw_L2) &
                            mw_L1>mw_L2 & !is.na(year_L1) & !year_L1 %in% gap_ev &
                            indexed_mw_L1==0),
      check2_F = lead(check2,1)
    ) %>% ungroup() %>%
    mutate(check2_F=replace_na(check2_F,0L),
           event_combined = case_when(check2==1 ~ 0L, check2_F==1 ~ 1L, TRUE~event_combined),
           check2 = case_when(check2_F==1 ~ 1L, TRUE~check2))

  # --- manual overrides ---
  if ("statename" %in% names(df)) {
    df <- df %>% mutate(
      event_combined = case_when(
        year==2015 & statename=="Vermont"      ~ 1L,
        year==2018 & statename=="Vermont"      ~ 0L,
        year==2003 & statename=="Oregon"       ~ 0L,
        year==2004 & statename=="Rhode Island" ~ 0L,
        year==2019 & statename=="Delaware"     ~ 0L,
        year==2019 & statename=="New Jersey"   ~ 0L,
        TRUE ~ event_combined
      )
    )
  } else {
    df <- df %>% mutate(
      event_combined = case_when(
        year==2015 & statefips==50 ~ 1L,
        year==2003 & statefips==41 ~ 0L,
        year==2004 & statefips==44 ~ 0L,
        TRUE ~ event_combined
      )
    )
  }
  # For CBP/QCEW16 (non-19), no Delaware/NJ override needed; already handled above by endy<2019

  # --- clean_control ---
  if (endy==2016) {
    g6r_cc <- list(c(1998,2001),c(2010,2011)); g5_cc<-c(2002,2012)
    g4_cc<-c(1992,2003,2013); g3_cc<-c(1993,2004,2014)
    g2_cc<-c(1994,2005,2015); g1_cc<-c(1995,2006,2016)
  } else {
    g6r_cc <- list(c(1998,2001),c(2010,2014)); g5_cc<-c(2002,2015)
    g4_cc<-c(1992,2003,2016); g3_cc<-c(1993,2004,2017)
    g2_cc<-c(1994,2005,2018); g1_cc<-c(1995,2006,2019)
  }
  in6_cc <- Reduce("|", lapply(g6r_cc, function(r) df$year>=r[1] & df$year<=r[2]))

  df <- df %>%
    group_by(across(all_of(unit_var))) %>% arrange(year, .by_group=TRUE) %>%
    mutate(
      mw_inc = replace_na(as.integer(mw>mw_L1 & mw>fed_mw), 0L),
      mi_L1=lag(mw_inc,1), mi_L2=lag(mw_inc,2), mi_L3=lag(mw_inc,3),
      mi_F1=lead(mw_inc,1), mi_F2=lead(mw_inc,2), mi_F3=lead(mw_inc,3),
      mi_F4=lead(mw_inc,4), mi_F5=lead(mw_inc,5)
    ) %>% ungroup() %>%
    mutate(across(c(mi_L1,mi_L2,mi_L3,mi_F1,mi_F2,mi_F3,mi_F4,mi_F5),~replace_na(.x,0L)))

  base_cc <- with(df, mi_L1==0 & mi_L2==0 & mi_L3==0 & mw_inc==0)
  df$clean_control <- as.integer(
    (in6_cc & base_cc & df$mi_F1==0 & df$mi_F2==0 & df$mi_F3==0 & df$mi_F4==0 & df$mi_F5==0) |
    (df$year %in% g5_cc & base_cc & df$mi_F1==0 & df$mi_F2==0 & df$mi_F3==0 & df$mi_F4==0) |
    (df$year %in% g4_cc & base_cc & df$mi_F1==0 & df$mi_F2==0 & df$mi_F3==0) |
    (df$year %in% g3_cc & base_cc & df$mi_F1==0 & df$mi_F2==0) |
    (df$year %in% g2_cc & base_cc & df$mi_F1==0) |
    (df$year %in% g1_cc & base_cc)
  )

  # --- dif variables ---
  dif_ev_vars <- intersect(c("lepop75","learn75","lmw","lemp75"), names(df))
  df <- make_difs(df, dif_ev_vars, endy, extpre)

  # --- keep only effectively used observations ---
  df <- df %>% filter(!is.na(lepop75_dif))

  if (!extpre) {
    df <- df %>%
      filter(!(!is.na(lepop75_dif9) & (is.na(lepop75_dif8)|is.na(lepop75_dif7)|is.na(lepop75_dif6)|is.na(lepop75_dif5)|is.na(lepop75_dif4)))) %>%
      filter(!(!is.na(lepop75_dif8) & (is.na(lepop75_dif7)|is.na(lepop75_dif6)|is.na(lepop75_dif5)|is.na(lepop75_dif4)))) %>%
      filter(!(!is.na(lepop75_dif7) & (is.na(lepop75_dif6)|is.na(lepop75_dif5)|is.na(lepop75_dif4)))) %>%
      filter(!(!is.na(lepop75_dif6) & (is.na(lepop75_dif5)|is.na(lepop75_dif4)))) %>%
      filter(!(!is.na(lepop75_dif5) & is.na(lepop75_dif4)))
  } else {
    df <- df %>%
      filter(!(!is.na(lepop75_dif14) & (is.na(lepop75_dif13)|is.na(lepop75_dif12)|is.na(lepop75_dif11)|is.na(lepop75_dif10)|is.na(lepop75_dif9)))) %>%
      filter(!(!is.na(lepop75_dif13) & (is.na(lepop75_dif12)|is.na(lepop75_dif11)|is.na(lepop75_dif10)|is.na(lepop75_dif9)))) %>%
      filter(!(!is.na(lepop75_dif12) & (is.na(lepop75_dif11)|is.na(lepop75_dif10)|is.na(lepop75_dif9)))) %>%
      filter(!(!is.na(lepop75_dif11) & (is.na(lepop75_dif10)|is.na(lepop75_dif9)))) %>%
      filter(!(!is.na(lepop75_dif10) & is.na(lepop75_dif9)))
  }

  # --- pair completeness ---
  df <- df %>%
    group_by(pair_id_num, year) %>%
    mutate(treatedn=sum(event_combined,na.rm=TRUE)) %>% ungroup() %>%
    filter(treatedn < 2) %>%
    filter(!year %in% c(1993,2001,2003,2011,2012)) %>%
    group_by(pair_id_num, year) %>%
    mutate(comp=n()) %>% ungroup() %>%
    filter(comp==2) %>%
    select(-treatedn,-comp)

  # --- event_total, control_total ---
  df <- df %>%
    group_by(pair_id_num, year) %>%
    mutate(event_total=sum(event_combined,na.rm=TRUE),
           control_total=sum(clean_control,na.rm=TRUE)) %>% ungroup() %>%
    filter(control_total==2 | (event_total==1 & control_total==1)) %>%
    group_by(year) %>%
    mutate(notreated=min(control_total,na.rm=TRUE)) %>% ungroup() %>%
    filter(notreated!=2) %>% select(-notreated)

  df
}

# =====================================================================
# Load inputs
# =====================================================================
cat("Loading inputs...\n")
mw_vz      <- read_dta(file.path(RAW_OTHER,"mw_state_annual_vz.dta"))
indexed_mw <- read_excel(file.path(RAW_OTHER,"indexed_mw.xlsx"))
cbp_mscz_raw <- read_dta(file.path(CLEAN_CBP,"mscz_sample.dta"))
cbp_bcp_raw  <- read_dta(file.path(CLEAN_CBP,"bcp_sample.dta"))
qcew_mscz_raw <- read_dta(file.path(CLEAN_QCEW,"mscz_sample.dta"))
qcew_bcp_raw  <- read_dta(file.path(CLEAN_QCEW,"bcp_sample.dta"))

# =====================================================================
# Script 4: CBP (endy=2016)
# =====================================================================
cat("=== CBP (endy=2016) ===\n")
cbp_mscz <- create_event_dataset(cbp_mscz_raw,"pair_id_czstate","emp75",1985,2016,
                                  mw_vz,indexed_mw,is_qcew=FALSE)
cat("CBP MSCZ:", nrow(cbp_mscz),"rows\n")
cbp_bcp  <- create_event_dataset(cbp_bcp_raw, "pair_id_county","emp75",1985,2016,
                                  mw_vz,indexed_mw,is_qcew=FALSE)
cat("CBP BCP:", nrow(cbp_bcp),"rows\n")
write_dta(cbp_mscz, file.path(OUT,"JNRR_cbp_msczes.dta"))
write_dta(cbp_bcp,  file.path(OUT,"JNRR_cbp_bcpes.dta"))
cbp_mscz_00 <- cbp_mscz %>% filter(year>=2000); cbp_bcp_00 <- cbp_bcp %>% filter(year>=2000)
write_dta(cbp_mscz_00, file.path(OUT,"JNRR_cbp_msczes_00.dta"))
write_dta(cbp_bcp_00,  file.path(OUT,"JNRR_cbp_bcpes_00.dta"))
cbp_mscz_full <- cbp_mscz %>% filter(!is.na(lepop75_dif9))
cbp_bcp_full  <- cbp_bcp  %>% filter(!is.na(lepop75_dif9))
write_dta(cbp_mscz_full, file.path(OUT,"JNRR_cbp_msczfull.dta"))
write_dta(cbp_bcp_full,  file.path(OUT,"JNRR_cbp_bcpfull.dta"))
cat("CBP _00:",nrow(cbp_mscz_00),nrow(cbp_bcp_00),"  _full:",nrow(cbp_mscz_full),nrow(cbp_bcp_full),"\n")

# =====================================================================
# Script 5: CBP extpre
# =====================================================================
cat("=== CBP extpre ===\n")
cbp_mscz_xp <- create_event_dataset(cbp_mscz_raw,"pair_id_czstate","emp75",1985,2016,
                                     mw_vz,indexed_mw,is_qcew=FALSE,extpre=TRUE)
cbp_bcp_xp  <- create_event_dataset(cbp_bcp_raw, "pair_id_county","emp75",1985,2016,
                                     mw_vz,indexed_mw,is_qcew=FALSE,extpre=TRUE)
cat("CBP extpre MSCZ:",nrow(cbp_mscz_xp),"BCP:",nrow(cbp_bcp_xp),"\n")
write_dta(cbp_mscz_xp, file.path(OUT,"JNRR_cbp_msczes_extpre.dta"))
write_dta(cbp_bcp_xp,  file.path(OUT,"JNRR_cbp_bcpes_extpre.dta"))

# =====================================================================
# Script 2: QCEW19 (endy=2019)
# =====================================================================
cat("=== QCEW19 (endy=2019) ===\n")
qcew19_mscz <- create_event_dataset(qcew_mscz_raw,"pair_id_czstate","annual_avg_emplvl75",
                                     1987,2019,mw_vz,indexed_mw,is_qcew=TRUE)
cat("QCEW19 MSCZ:",nrow(qcew19_mscz),"rows\n")
qcew19_bcp  <- create_event_dataset(qcew_bcp_raw, "pair_id_county","annual_avg_emplvl75",
                                     1987,2019,mw_vz,indexed_mw,is_qcew=TRUE)
cat("QCEW19 BCP:",nrow(qcew19_bcp),"rows\n")
write_dta(qcew19_mscz, file.path(OUT,"JNRR_qcew19_msczes.dta"))
write_dta(qcew19_bcp,  file.path(OUT,"JNRR_qcew19_bcpes.dta"))
qcew19_mscz_00 <- qcew19_mscz %>% filter(year>=2000)
qcew19_bcp_00  <- qcew19_bcp  %>% filter(year>=2000)
write_dta(qcew19_mscz_00, file.path(OUT,"JNRR_qcew19_msczes_00.dta"))
write_dta(qcew19_bcp_00,  file.path(OUT,"JNRR_qcew19_bcpes_00.dta"))
write_dta(qcew19_mscz %>% filter(!is.na(lepop75_dif9)), file.path(OUT,"JNRR_qcew19_msczfull.dta"))
write_dta(qcew19_bcp  %>% filter(!is.na(lepop75_dif9)), file.path(OUT,"JNRR_qcew19_bcpfull.dta"))

# =====================================================================
# Script 3: QCEW16 (endy=2016)
# =====================================================================
cat("=== QCEW16 (endy=2016) ===\n")
qcew16_mscz <- create_event_dataset(qcew_mscz_raw,"pair_id_czstate","annual_avg_emplvl75",
                                     1987,2016,mw_vz,indexed_mw,is_qcew=TRUE)
cat("QCEW16 MSCZ:",nrow(qcew16_mscz),"rows\n")
qcew16_bcp  <- create_event_dataset(qcew_bcp_raw, "pair_id_county","annual_avg_emplvl75",
                                     1987,2016,mw_vz,indexed_mw,is_qcew=TRUE)
cat("QCEW16 BCP:",nrow(qcew16_bcp),"rows\n")
write_dta(qcew16_mscz, file.path(OUT,"JNRR_qcew16_msczes.dta"))
write_dta(qcew16_bcp,  file.path(OUT,"JNRR_qcew16_bcpes.dta"))
qcew16_mscz_00 <- qcew16_mscz %>% filter(year>=2000)
qcew16_bcp_00  <- qcew16_bcp  %>% filter(year>=2000)
write_dta(qcew16_mscz_00, file.path(OUT,"JNRR_qcew16_msczes_00.dta"))
write_dta(qcew16_bcp_00,  file.path(OUT,"JNRR_qcew16_bcpes_00.dta"))
write_dta(qcew16_mscz %>% filter(!is.na(lepop75_dif9)), file.path(OUT,"JNRR_qcew16_msczfull.dta"))
write_dta(qcew16_bcp  %>% filter(!is.na(lepop75_dif9)), file.path(OUT,"JNRR_qcew16_bcpfull.dta"))

# =====================================================================
# Script 6: Common-pairs
# =====================================================================
cat("=== Common-pairs ===\n")

# QCEW16 BCP: rename pair_id->countypair_id, countyfips->county
qss_bcp <- qcew16_bcp %>%
  mutate(qcewsample=1L) %>%
  rename(countypair_id=pair_id, county=countyfips)
qss_bcp_00 <- qcew16_bcp_00 %>%
  mutate(qcewsample=1L) %>%
  rename(countypair_id=pair_id, county=countyfips)
qss_bcp_full <- (qcew16_bcp %>% filter(!is.na(lepop75_dif9))) %>%
  mutate(qcewsample=1L) %>%
  rename(countypair_id=pair_id, county=countyfips)

# QCEW16 MSCZ: drop pair_id_num, rename pair_id->pair_id_num, gen czonestate
make_qss_mscz <- function(d) {
  d %>% mutate(qcewsample=1L) %>%
    select(-any_of("pair_id_num")) %>%
    rename(pair_id_num=pair_id) %>%
    mutate(czonestate=as.numeric(czone)*100+as.numeric(statefips))
}
qss_mscz      <- make_qss_mscz(qcew16_mscz)
qss_mscz_00   <- make_qss_mscz(qcew16_mscz_00)
qss_mscz_full <- make_qss_mscz(qcew16_mscz %>% filter(!is.na(lepop75_dif9)))

write_dta(qss_mscz,      file.path(OUT,"JNRR_qcewss_msczes.dta"))
write_dta(qss_mscz_00,   file.path(OUT,"JNRR_qcewss_msczes_00.dta"))
write_dta(qss_mscz_full, file.path(OUT,"JNRR_qcewss_msczfull.dta"))
write_dta(qss_bcp,       file.path(OUT,"JNRR_qcewss_bcpes.dta"))
write_dta(qss_bcp_00,    file.path(OUT,"JNRR_qcewss_bcpes_00.dta"))
write_dta(qss_bcp_full,  file.path(OUT,"JNRR_qcewss_bcpfull.dta"))

# CBP common-pairs MSCZ
cbp_ss_mscz_key      <- qss_mscz %>% select(year,pair_id_num,czonestate) %>% distinct()
cbp_ss_mscz_00_key   <- qss_mscz_00 %>% select(year,pair_id_num,czonestate) %>% distinct()
cbp_ss_mscz_full_key <- qss_mscz_full %>% select(year,pair_id_num,czonestate) %>% distinct()

css_mscz      <- cbp_mscz      %>% inner_join(cbp_ss_mscz_key,      by=c("year","pair_id_num","czonestate")) %>% mutate(commonsample=1L)
css_mscz_00   <- cbp_mscz_00   %>% inner_join(cbp_ss_mscz_00_key,   by=c("year","pair_id_num","czonestate")) %>% mutate(commonsample=1L)
css_mscz_full <- cbp_mscz_full %>% inner_join(cbp_ss_mscz_full_key, by=c("year","pair_id_num","czonestate")) %>% mutate(commonsample=1L)

# CBP common-pairs BCP
cbp_ss_bcp_key      <- qss_bcp %>% select(year,countypair_id,county) %>% distinct()
cbp_ss_bcp_00_key   <- qss_bcp_00 %>% select(year,countypair_id,county) %>% distinct()
cbp_ss_bcp_full_key <- qss_bcp_full %>% select(year,countypair_id,county) %>% distinct()

css_bcp      <- cbp_bcp      %>% inner_join(cbp_ss_bcp_key,      by=c("year","countypair_id","county")) %>% mutate(commonsample=1L)
css_bcp_00   <- cbp_bcp_00   %>% inner_join(cbp_ss_bcp_00_key,   by=c("year","countypair_id","county")) %>% mutate(commonsample=1L)
css_bcp_full <- cbp_bcp_full %>% inner_join(cbp_ss_bcp_full_key, by=c("year","countypair_id","county")) %>% mutate(commonsample=1L)

write_dta(css_mscz,      file.path(OUT,"JNRR_cbpss_msczes.dta"))
write_dta(css_mscz_00,   file.path(OUT,"JNRR_cbpss_msczes_00.dta"))
write_dta(css_mscz_full, file.path(OUT,"JNRR_cbpss_msczfull.dta"))
write_dta(css_bcp,       file.path(OUT,"JNRR_cbpss_bcpes.dta"))
write_dta(css_bcp_00,    file.path(OUT,"JNRR_cbpss_bcpes_00.dta"))
write_dta(css_bcp_full,  file.path(OUT,"JNRR_cbpss_bcpfull.dta"))

# Update qcewss to intersection with cbpss
cbpss_mscz_key      <- css_mscz      %>% select(year,pair_id_num,czonestate) %>% distinct() %>% mutate(commonsample=1L)
cbpss_mscz_00_key   <- css_mscz_00   %>% select(year,pair_id_num,czonestate) %>% distinct() %>% mutate(commonsample=1L)
cbpss_mscz_full_key <- css_mscz_full %>% select(year,pair_id_num,czonestate) %>% distinct() %>% mutate(commonsample=1L)

qss_mscz2      <- qss_mscz      %>% inner_join(cbpss_mscz_key,      by=c("year","pair_id_num","czonestate"))
qss_mscz_002   <- qss_mscz_00   %>% inner_join(cbpss_mscz_00_key,   by=c("year","pair_id_num","czonestate"))
qss_mscz_full2 <- qss_mscz_full %>% inner_join(cbpss_mscz_full_key, by=c("year","pair_id_num","czonestate"))

cbpss_bcp_key      <- css_bcp      %>% select(year,countypair_id,county) %>% distinct() %>% mutate(commonsample=1L)
cbpss_bcp_00_key   <- css_bcp_00   %>% select(year,countypair_id,county) %>% distinct() %>% mutate(commonsample=1L)
cbpss_bcp_full_key <- css_bcp_full %>% select(year,countypair_id,county) %>% distinct() %>% mutate(commonsample=1L)

qss_bcp2      <- qss_bcp      %>% inner_join(cbpss_bcp_key,      by=c("year","countypair_id","county"))
qss_bcp_002   <- qss_bcp_00   %>% inner_join(cbpss_bcp_00_key,   by=c("year","countypair_id","county"))
qss_bcp_full2 <- qss_bcp_full %>% inner_join(cbpss_bcp_full_key, by=c("year","countypair_id","county"))

write_dta(qss_mscz2,      file.path(OUT,"JNRR_qcewss_msczes.dta"))
write_dta(qss_mscz_002,   file.path(OUT,"JNRR_qcewss_msczes_00.dta"))
write_dta(qss_mscz_full2, file.path(OUT,"JNRR_qcewss_msczfull.dta"))
write_dta(qss_bcp2,       file.path(OUT,"JNRR_qcewss_bcpes.dta"))
write_dta(qss_bcp_002,    file.path(OUT,"JNRR_qcewss_bcpes_00.dta"))
write_dta(qss_bcp_full2,  file.path(OUT,"JNRR_qcewss_bcpfull.dta"))

# =====================================================================
# Summary
# =====================================================================
cat("\n=== Row counts (new vs shipped) ===\n")
shipped_dir <- "/workspace/repo/JNRRes/out/intermediate_results"
for (f in sort(list.files(OUT, pattern="\\.dta$", full.names=TRUE))) {
  fname <- basename(f)
  n_new <- tryCatch(nrow(read_dta(f)), error=function(e) "ERR")
  n_ref <- tryCatch(nrow(read_dta(file.path(shipped_dir,fname))), error=function(e) "N/A")
  flag  <- if (is.numeric(n_new) && is.numeric(n_ref)) ifelse(n_new==n_ref,"MATCH","DIFF") else ""
  cat(sprintf("%-45s new=%-6s shipped=%-6s %s\n", fname, n_new, n_ref, flag))
}
cat("DONE.\n")
