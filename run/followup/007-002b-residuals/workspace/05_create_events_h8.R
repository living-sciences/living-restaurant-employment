#!/usr/bin/env Rscript -I
# C1 corrective: event detection with n_leads=8 for true h=6-8 construction.
# Builds leads F1-F8 on the FULL unit x year grid BEFORE sample filters,
# so all cohorts (including 2013-2017) can enter at h=6-8 where in-range.
# CBP: endy=2023 (1990-2023 panel)
# QCEW: endy=2025 (1990-2025 panel)

suppressPackageStartupMessages({
  library(haven); library(dplyr); library(tidyr); library(readxl); library(zoo)
})

WS   <- "/workspace/eval/followup/007-002b-residuals/workspace"
DATA <- "/workspace/eval/followup/007-002b-residuals/workspace/data"
OUT  <- "/workspace/eval/followup/007-002b-residuals/results"
RAW_OTHER <- "/workspace/eval/replication/codebase/DRBS/data/raw/other"

dir.create(OUT, showWarnings=FALSE, recursive=TRUE)

# ============================================================
# Generalised group-year helper
# endy-based groups (works for any endy >= 2016)
# ============================================================
make_groups <- function(endy) {
  list(
    g6r = list(c(1998,2001), c(2010, endy-5)),
    g5  = c(2002, endy-4),
    g4  = c(1992, 2003, endy-3),
    g3  = c(1993, 2004, endy-2),
    g2  = c(1994, 2005, endy-1),
    g1  = c(1995, 2006, endy)
  )
}

add_lags_leads <- function(df, vars, n_lags, n_leads, grp) {
  df <- df %>% group_by(across(all_of(grp))) %>% arrange(year, .by_group=TRUE)
  for (v in vars) {
    for (i in seq_len(n_lags))  df <- df %>% mutate(!!paste0(v,"_L",i) := lag(.data[[v]],i))
    for (i in seq_len(n_leads)) df <- df %>% mutate(!!paste0(v,"_F",i) := lead(.data[[v]],i))
  }
  df %>% ungroup()
}

post_mean <- function(df, var, endy) {
  g <- make_groups(endy)
  in6 <- Reduce("|", lapply(g$g6r, function(r) df$year>=r[1] & df$year<=r[2]))
  v0 <- var
  f1 <- paste0(var,"_F1"); f2 <- paste0(var,"_F2")
  f3 <- paste0(var,"_F3"); f4 <- paste0(var,"_F4"); f5 <- paste0(var,"_F5")
  df %>% mutate(
    !!paste0(var,"_post") := case_when(
      in6                  ~ rowMeans(cbind(.data[[v0]],.data[[f1]],.data[[f2]],.data[[f3]],.data[[f4]],.data[[f5]]),na.rm=TRUE),
      year %in% g$g5       ~ rowMeans(cbind(.data[[v0]],.data[[f1]],.data[[f2]],.data[[f3]],.data[[f4]]),na.rm=TRUE),
      year %in% g$g4       ~ rowMeans(cbind(.data[[v0]],.data[[f1]],.data[[f2]],.data[[f3]]),na.rm=TRUE),
      year %in% g$g3       ~ rowMeans(cbind(.data[[v0]],.data[[f1]],.data[[f2]]),na.rm=TRUE),
      year %in% g$g2       ~ rowMeans(cbind(.data[[v0]],.data[[f1]]),na.rm=TRUE),
      year %in% g$g1       ~ .data[[v0]],
      TRUE                 ~ NA_real_
    )
  )
}

make_max_lmw_dif <- function(df, endy) {
  g <- make_groups(endy)
  in6 <- Reduce("|", lapply(g$g6r, function(r) df$year>=r[1] & df$year<=r[2]))
  df %>% mutate(
    max_lmw_dif = case_when(
      in6              ~ lmw_F5 - lmw_L1,
      year %in% g$g5   ~ lmw_F4 - lmw_L1,
      year %in% g$g4   ~ lmw_F3 - lmw_L1,
      year %in% g$g3   ~ lmw_F2 - lmw_L1,
      year %in% g$g2   ~ lmw_F1 - lmw_L1,
      year %in% g$g1   ~ lmw    - lmw_L1,
      TRUE             ~ NA_real_
    )
  )
}

make_difs <- function(df, vars, endy, extpre=FALSE) {
  gap <- c(1990,1991,1996,1997,2007,2008,2009)
  for (v in vars) {
    p1 <- paste0(v,"_L1")
    if (!extpre) {
      df <- df %>% mutate(
        !!paste0(v,"_dif1")  := .data[[paste0(v,"_L3")]] - .data[[p1]],
        !!paste0(v,"_dif2")  := .data[[paste0(v,"_L2")]] - .data[[p1]],
        !!paste0(v,"_dif3")  := 0,
        !!paste0(v,"_dif4")  := .data[[v]] - .data[[p1]],
        !!paste0(v,"_dif5")  := .data[[paste0(v,"_F1")]] - .data[[p1]],
        !!paste0(v,"_dif6")  := .data[[paste0(v,"_F2")]] - .data[[p1]],
        !!paste0(v,"_dif7")  := .data[[paste0(v,"_F3")]] - .data[[p1]],
        !!paste0(v,"_dif8")  := .data[[paste0(v,"_F4")]] - .data[[p1]],
        !!paste0(v,"_dif9")  := .data[[paste0(v,"_F5")]] - .data[[p1]],
        !!paste0(v,"_dif10") := .data[[paste0(v,"_F6")]] - .data[[p1]],
        !!paste0(v,"_dif11") := .data[[paste0(v,"_F7")]] - .data[[p1]],
        !!paste0(v,"_dif12") := .data[[paste0(v,"_F8")]] - .data[[p1]]
      )
      for (i in 1:12) df[[paste0(v,"_dif",i)]][df$year %in% gap] <- NA
      # endy-based masking: dif[9+k] masked for years where F[5+k] is out of range
      df[[paste0(v,"_dif12")]][df$year %in% c(1992:1995,2002:2006,seq(endy-7,endy))] <- NA
      df[[paste0(v,"_dif11")]][df$year %in% c(1992:1995,2002:2006,seq(endy-6,endy))] <- NA
      df[[paste0(v,"_dif10")]][df$year %in% c(1992:1995,2002:2006,seq(endy-5,endy))] <- NA
      df[[paste0(v,"_dif9")]][df$year %in% c(1992:1995,2002:2006,seq(endy-4,endy))] <- NA
      df[[paste0(v,"_dif8")]][df$year %in% c(1992:1995,2003:2006,seq(endy-3,endy))] <- NA
      df[[paste0(v,"_dif7")]][df$year %in% c(1993:1995,2004:2006,seq(endy-2,endy))] <- NA
      df[[paste0(v,"_dif6")]][df$year %in% c(1994:1995,2005:2006,seq(endy-1,endy))] <- NA
      df[[paste0(v,"_dif5")]][df$year %in% c(1995,2006,endy)] <- NA
    } else {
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
# MAIN: create_event_dataset (extended version)
# ============================================================
create_event_dataset <- function(df0, unit_var, emp_var, pre_start, endy,
                                  mw_ext, indexed_mw, is_qcew, extpre=FALSE) {
  df <- df0
  if (!"lepop75" %in% names(df))
    df$lepop75 <- log(df[[emp_var]] / df$pop)

  id_cols <- intersect(c("pair_id_num","czone","pair_id","czonestate","czstate",
                         "statename","stateabb","countypair","countypair_id",
                         "county","pair_id_county","bordersegment","pair_id_czstate"),
                       names(df))
  id_cols <- setdiff(id_cols, unit_var)

  unit_meta <- df %>%
    group_by(across(all_of(unit_var))) %>%
    summarise(
      statefips = first(na.omit(statefips)),
      across(all_of(id_cols), ~ first(na.omit(.))),
      .groups = "drop"
    )

  max_yr <- max(df$year, na.rm=TRUE)
  all_years <- seq(pre_start, max_yr)

  full_grid <- expand.grid(
    .unit = unique(df[[unit_var]]),
    year  = all_years, stringsAsFactors=FALSE
  ) %>% rename(!!unit_var := .unit)

  df <- full_grid %>%
    left_join(df, by=c(unit_var, "year")) %>%
    arrange(.data[[unit_var]], year)

  for (col in c("statefips", id_cols)) {
    if (col %in% names(df)) {
      df <- df %>%
        group_by(across(all_of(unit_var))) %>%
        arrange(year, .by_group=TRUE) %>%
        mutate(!!col := first(na.omit(.data[[col]]))) %>%
        ungroup()
    }
  }

  # MW merge using extended panel
  mw_sel <- mw_ext %>% select(statefips, year, max_mw, max_fed_mw)
  df <- df %>% left_join(mw_sel, by=c("statefips","year"))

  if (!is_qcew) {
    df <- df %>% mutate(mw = max_mw, lmw = log(max_mw))
  } else {
    df <- df %>% mutate(
      mw  = ifelse(is.na(mw),  pmax(max_mw, max_fed_mw), mw),
      lmw = ifelse(is.na(lmw), log(pmax(max_mw, max_fed_mw)), lmw)
    )
  }
  df <- df %>% select(-max_mw, -max_fed_mw)

  if ("fed_mw" %in% names(df)) {
    if (is_qcew) {
      df <- df %>%
        group_by(across(all_of(unit_var))) %>%
        arrange(year, .by_group=TRUE) %>%
        mutate(fed_mw = na.locf(fed_mw, na.rm=FALSE, fromLast=TRUE)) %>%
        ungroup()
    }
  } else {
    df$fed_mw <- NA_real_
  }

  df <- df %>%
    left_join(indexed_mw %>% select(statefips, index_start), by="statefips") %>%
    mutate(indexed_mw_flag = as.integer(!is.na(index_start) & year >= index_start),
           indexed_mw_flag = replace_na(indexed_mw_flag, 0L))

  ev_vars <- intersect(c("lemp75","learn75","lepop75","lmw","lpop",
                         "lemp_other","learn_other"), names(df))
  n_lags <- if (extpre) 8 else 3
  df <- add_lags_leads(df, ev_vars, n_lags, 8, unit_var)

  df <- df %>%
    group_by(across(all_of(unit_var))) %>% arrange(year, .by_group=TRUE) %>%
    mutate(mw_L1=lag(mw,1), mw_L2=lag(mw,2),
           year_L1=lag(year,1), indexed_mw_L1=lag(indexed_mw_flag,1)) %>%
    ungroup() %>%
    mutate(indexed_mw_L1 = replace_na(indexed_mw_L1, 0L))

  for (v in ev_vars) {
    df <- post_mean(df, v, endy)
    df[[paste0(v,"_dif")]] <- df[[paste0(v,"_post")]] - df[[paste0(v,"_L1")]]
  }
  df <- make_max_lmw_dif(df, endy)

  # Event detection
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

  # Rolling-back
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

  # Manual overrides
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

  # Clean control
  g <- make_groups(endy)
  in6_cc <- Reduce("|", lapply(g$g6r, function(r) df$year>=r[1] & df$year<=r[2]))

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
    (df$year %in% g$g5 & base_cc & df$mi_F1==0 & df$mi_F2==0 & df$mi_F3==0 & df$mi_F4==0) |
    (df$year %in% g$g4 & base_cc & df$mi_F1==0 & df$mi_F2==0 & df$mi_F3==0) |
    (df$year %in% g$g3 & base_cc & df$mi_F1==0 & df$mi_F2==0) |
    (df$year %in% g$g2 & base_cc & df$mi_F1==0) |
    (df$year %in% g$g1 & base_cc)
  )

  # Dif variables
  dif_ev_vars <- intersect(c("lepop75","learn75","lmw","lemp75"), names(df))
  df <- make_difs(df, dif_ev_vars, endy, extpre)

  # Keep used observations
  df <- df %>% filter(!is.na(lepop75_dif))

  if (!extpre) {
    df <- df %>%
      filter(!(!is.na(lepop75_dif12) & (is.na(lepop75_dif11)|is.na(lepop75_dif10)|is.na(lepop75_dif9)|is.na(lepop75_dif8)|is.na(lepop75_dif7)|is.na(lepop75_dif6)|is.na(lepop75_dif5)|is.na(lepop75_dif4)))) %>%
      filter(!(!is.na(lepop75_dif11) & (is.na(lepop75_dif10)|is.na(lepop75_dif9)|is.na(lepop75_dif8)|is.na(lepop75_dif7)|is.na(lepop75_dif6)|is.na(lepop75_dif5)|is.na(lepop75_dif4)))) %>%
      filter(!(!is.na(lepop75_dif10) & (is.na(lepop75_dif9)|is.na(lepop75_dif8)|is.na(lepop75_dif7)|is.na(lepop75_dif6)|is.na(lepop75_dif5)|is.na(lepop75_dif4)))) %>%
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

  # Pair completeness
  df <- df %>%
    group_by(pair_id_num, year) %>%
    mutate(treatedn=sum(event_combined,na.rm=TRUE)) %>% ungroup() %>%
    filter(treatedn < 2) %>%
    filter(!year %in% c(1993,2001,2003,2011,2012)) %>%
    group_by(pair_id_num, year) %>%
    mutate(comp=n()) %>% ungroup() %>%
    filter(comp==2) %>%
    select(-treatedn,-comp)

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

# ============================================================
# Load inputs
# ============================================================
cat("Loading MW and indexed_mw...\n")
mw_ext <- read.csv(file.path(DATA, "mw_annual_full_1974_2025.csv"),
                   stringsAsFactors=FALSE)
mw_ext$statefips <- as.integer(mw_ext$statefips)
cat("MW ext:", nrow(mw_ext), "rows, years", min(mw_ext$year), "-", max(mw_ext$year), "\n")

indexed_mw <- read_excel(file.path(RAW_OTHER, "indexed_mw.xlsx"))
cat("Indexed MW states:", nrow(indexed_mw), "\n")

# Load extended sample CSVs
cat("Loading extended sample CSVs...\n")
cbp_bcp_raw   <- read.csv(file.path(DATA, "cbp_bcp_extended_1990_2023.csv"), stringsAsFactors=FALSE)
cbp_mscz_raw  <- read.csv(file.path(DATA, "cbp_mscz_extended_1990_2023.csv"), stringsAsFactors=FALSE)
qcew_bcp_raw  <- read.csv(file.path(DATA, "qcew_bcp_extended_1990_2025.csv"), stringsAsFactors=FALSE)
qcew_mscz_raw <- read.csv(file.path(DATA, "qcew_mscz_extended_1990_2025.csv"), stringsAsFactors=FALSE)

# Fix column types
for (df_name in c("cbp_bcp_raw","cbp_mscz_raw","qcew_bcp_raw","qcew_mscz_raw")) {
  df <- get(df_name)
  df$year <- as.integer(df$year)
  if ("statefips" %in% names(df)) df$statefips <- as.integer(df$statefips)
  if ("pair_id_num" %in% names(df)) df$pair_id_num <- as.numeric(df$pair_id_num)
  assign(df_name, df)
}

# Fix employment column names for QCEW (annual_avg_emplvl75 → used as lemp75)
# The function needs emp_var and pop to compute lepop75
# QCEW BCP uses annual_avg_emplvl75
if (!"emp75" %in% names(qcew_bcp_raw))
  qcew_bcp_raw$emp75 <- qcew_bcp_raw$annual_avg_emplvl75
if (!"emp75" %in% names(qcew_mscz_raw))
  qcew_mscz_raw$emp75 <- qcew_mscz_raw$annual_avg_emplvl75

# pre-compute log employment where missing
for (df_name in c("cbp_bcp_raw","cbp_mscz_raw","qcew_bcp_raw","qcew_mscz_raw")) {
  df <- get(df_name)
  df$emp75 <- as.numeric(df$emp75)
  df$pop   <- as.numeric(df$pop)
  if (!"lemp75" %in% names(df) || all(is.na(df$lemp75)))
    df$lemp75 <- log(df$emp75)
  if (!"lpop" %in% names(df) || all(is.na(df$lpop)))
    df$lpop <- log(df$pop)
  assign(df_name, df)
}

cat("Sample sizes: CBP BCP", nrow(cbp_bcp_raw), "MSCZ", nrow(cbp_mscz_raw),
    "QCEW BCP", nrow(qcew_bcp_raw), "MSCZ", nrow(qcew_mscz_raw), "\n")

# ============================================================
# CBP (endy=2023)
# ============================================================
cat("=== CBP (endy=2023) ===\n")
cbp_mscz <- create_event_dataset(cbp_mscz_raw, "pair_id_czstate", "emp75",
                                   1985, 2023, mw_ext, indexed_mw, is_qcew=FALSE)
cat("CBP MSCZ:", nrow(cbp_mscz), "rows\n")

cbp_bcp <- create_event_dataset(cbp_bcp_raw, "pair_id_county", "emp75",
                                  1985, 2023, mw_ext, indexed_mw, is_qcew=FALSE)
cat("CBP BCP:", nrow(cbp_bcp), "rows\n")

write.csv(cbp_mscz, file.path(OUT, "events_cbp_mscz_2023.csv"), row.names=FALSE)
write.csv(cbp_bcp,  file.path(OUT, "events_cbp_bcp_2023.csv"),  row.names=FALSE)

cbp_bcp_full  <- cbp_bcp  %>% filter(!is.na(lepop75_dif9))
cbp_mscz_full <- cbp_mscz %>% filter(!is.na(lepop75_dif9))
write.csv(cbp_bcp_full,  file.path(OUT, "events_cbp_bcp_2023_full.csv"),  row.names=FALSE)
write.csv(cbp_mscz_full, file.path(OUT, "events_cbp_mscz_2023_full.csv"), row.names=FALSE)
cat("CBP _full (h5): BCP", nrow(cbp_bcp_full), "MSCZ", nrow(cbp_mscz_full), "\n")
cbp_bcp_h8  <- cbp_bcp  %>% filter(!is.na(lepop75_dif12))
cbp_mscz_h8 <- cbp_mscz %>% filter(!is.na(lepop75_dif12))
write.csv(cbp_bcp_h8,  file.path(OUT, "events_cbp_bcp_2023_h8.csv"),  row.names=FALSE)
write.csv(cbp_mscz_h8, file.path(OUT, "events_cbp_mscz_2023_h8.csv"), row.names=FALSE)
cat("CBP _h8: BCP", nrow(cbp_bcp_h8), "MSCZ", nrow(cbp_mscz_h8), "\n")

# Event list for CBP
cbp_events <- cbp_bcp %>%
  filter(event_combined==1) %>%
  select(year, statefips, statename=if("statename" %in% names(.)) "statename" else NULL,
         pair_id_num) %>%
  distinct(year, statefips, .keep_all=TRUE) %>%
  arrange(year, statefips)
# Handle statename column safely
if (!"statename" %in% names(cbp_events)) {
  cbp_events$statename <- NA_character_
}
cbp_events <- cbp_bcp %>%
  filter(event_combined==1) %>%
  select(year, statefips, any_of("statename")) %>%
  distinct() %>%
  arrange(year, statefips)
write.csv(cbp_events, file.path(OUT, "event_list_cbp_2023.csv"), row.names=FALSE)
cat("CBP events:", nrow(cbp_events), "\n")

# ============================================================
# QCEW (endy=2025)
# ============================================================
cat("=== QCEW (endy=2025) ===\n")
qcew_mscz <- create_event_dataset(qcew_mscz_raw, "pair_id_czstate", "emp75",
                                    1985, 2025, mw_ext, indexed_mw, is_qcew=TRUE)
cat("QCEW MSCZ:", nrow(qcew_mscz), "rows\n")

qcew_bcp <- create_event_dataset(qcew_bcp_raw, "pair_id_county", "emp75",
                                   1985, 2025, mw_ext, indexed_mw, is_qcew=TRUE)
cat("QCEW BCP:", nrow(qcew_bcp), "rows\n")

write.csv(qcew_mscz, file.path(OUT, "events_qcew_mscz_2025.csv"), row.names=FALSE)
write.csv(qcew_bcp,  file.path(OUT, "events_qcew_bcp_2025.csv"),  row.names=FALSE)

qcew_bcp_full  <- qcew_bcp  %>% filter(!is.na(lepop75_dif9))
qcew_mscz_full <- qcew_mscz %>% filter(!is.na(lepop75_dif9))
write.csv(qcew_bcp_full,  file.path(OUT, "events_qcew_bcp_2025_full.csv"),  row.names=FALSE)
write.csv(qcew_mscz_full, file.path(OUT, "events_qcew_mscz_2025_full.csv"), row.names=FALSE)
cat("QCEW _full (h5): BCP", nrow(qcew_bcp_full), "MSCZ", nrow(qcew_mscz_full), "\n")
qcew_bcp_h8  <- qcew_bcp  %>% filter(!is.na(lepop75_dif12))
qcew_mscz_h8 <- qcew_mscz %>% filter(!is.na(lepop75_dif12))
write.csv(qcew_bcp_h8,  file.path(OUT, "events_qcew_bcp_2025_h8.csv"),  row.names=FALSE)
write.csv(qcew_mscz_h8, file.path(OUT, "events_qcew_mscz_2025_h8.csv"), row.names=FALSE)
cat("QCEW _h8: BCP", nrow(qcew_bcp_h8), "MSCZ", nrow(qcew_mscz_h8), "\n")

qcew_events <- qcew_bcp %>%
  filter(event_combined==1) %>%
  select(year, statefips, any_of("statename")) %>%
  distinct() %>%
  arrange(year, statefips)
write.csv(qcew_events, file.path(OUT, "event_list_qcew_2025.csv"), row.names=FALSE)
cat("QCEW events:", nrow(qcew_events), "\n")

cat("\n=== DONE: 05_create_events_h8.R ===\n")
