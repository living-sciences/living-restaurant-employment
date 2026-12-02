#!/usr/bin/env Rscript
# Port of figureA1.do — Ever-treated vs never-treated state trends
suppressPackageStartupMessages({
  library(haven); library(dplyr); library(ggplot2); library(tidyr)
})

CLEAN <- "/workspace/repo/DRBS/data/clean"
RAW   <- "/workspace/repo/DRBS/data/raw"
OUT_F <- "/workspace/output/replication/codebase/JNRRes/out/figures"
dir.create(OUT_F, recursive=TRUE, showWarnings=FALSE)

# ============================================================
# A. QCEW: ever-treated vs never-treated
# ============================================================
qcew <- read_dta(file.path(CLEAN,"qcew/qcew_annual_clean_state_fig_A1.dta"))

qcew <- qcew %>%
  mutate(
    epop55 = annual_avg_emplvl55 / pop,
    lepop55 = log(epop55),
    lemp55  = log(annual_avg_emplvl55)
  )

# Identify treated states: ever had mw > lagged mw and mw > fed_mw
qcew <- qcew %>%
  arrange(statefips, year) %>%
  group_by(statefips) %>%
  mutate(
    mw_lag = lag(mw),
    high_mw_tag = if_else(mw > mw_lag & mw > fed_mw, 1L, NA_integer_)
  ) %>%
  mutate(treat = max(high_mw_tag, na.rm=TRUE)) %>%
  ungroup() %>%
  mutate(treat = if_else(is.finite(treat), treat, 0L))

# Collapse to treat × year
qcew_collapsed <- qcew %>%
  group_by(treat, year) %>%
  summarise(emp55 = sum(annual_avg_emplvl55, na.rm=TRUE),
            pop   = sum(pop, na.rm=TRUE), .groups="drop") %>%
  mutate(lemp = log(emp55), lepop = log(emp55/pop)) %>%
  select(year, treat, lemp, lepop)

wide_q <- qcew_collapsed %>%
  pivot_wider(id_cols=year, names_from=treat, values_from=c(lemp, lepop),
              names_sep="")

# figureA1a_qcew: log employment by treat group
p_a1a_q <- ggplot(wide_q, aes(x=year)) +
  geom_line(aes(y=lemp1), color="blue") +
  geom_line(aes(y=lemp0), color="red", linetype="dashed") +
  scale_x_continuous(breaks=seq(1990,2020,5)) +
  labs(title="QCEW", x="Year", y="Log restaurant employment") +
  theme_bw(base_size=9)

# figureA1b_qcew: differences
wide_q <- wide_q %>%
  arrange(year) %>%
  mutate(lempdif = lemp1 - lemp0, lepopdif = lepop1 - lepop0)

p_a1b_q <- ggplot(wide_q, aes(x=year)) +
  geom_line(aes(y=lempdif), color="blue") +
  geom_line(aes(y=lepopdif), color="red", linetype="dashed") +
  scale_x_continuous(breaks=seq(1990,2020,5)) +
  labs(title="QCEW", x="Year", y="Log employment difference") +
  theme_bw(base_size=9)

ggsave(file.path(OUT_F,"figureA1a_qcew.pdf"), p_a1a_q, width=5, height=4)
ggsave(file.path(OUT_F,"figureA1b_qcew.pdf"), p_a1b_q, width=5, height=4)
cat("Written figureA1a_qcew.pdf, figureA1b_qcew.pdf\n")

# ============================================================
# B. CBP: ever-treated vs always-federal-MW bound
# ============================================================
cbp <- read_dta(file.path(RAW,"jnr-cbp/cbp_czone_state_20ind_sample.dta"))

# Drop DC
cbp <- cbp %>% filter(!(czone==11304 & state==11))

# Keep restaurants (wagerank90==1)
cbp <- cbp %>% filter(wagerank90==1)

# States always at federal MW (fed=1)
fed_states <- c(1,13,16,18,20,21,22,28,38,40,45,47,48,49,51,56)
cbp <- cbp %>% mutate(fed = if_else(state %in% fed_states, 1L, 0L))

# Collapse to year × fed (treat = 1 - fed)
cbp_c <- cbp %>%
  group_by(year, fed) %>%
  summarise(emp = sum(emp, na.rm=TRUE),
            workagepop = sum(workagepop, na.rm=TRUE), .groups="drop") %>%
  mutate(treat = 1 - fed,
         lemp  = log(emp),
         lepop = log(emp/workagepop)) %>%
  select(year, treat, lemp, lepop)

wide_c <- cbp_c %>%
  pivot_wider(id_cols=year, names_from=treat, values_from=c(lemp,lepop), names_sep="") %>%
  arrange(year)

p_a1a_c <- ggplot(wide_c, aes(x=year)) +
  geom_line(aes(y=lemp1), color="blue") +
  geom_line(aes(y=lemp0), color="red", linetype="dashed") +
  scale_x_continuous(breaks=seq(1990,2015,5)) +
  labs(title="CBP", x="Year", y="Log restaurant employment") +
  theme_bw(base_size=9)

wide_c <- wide_c %>%
  mutate(lempdif = lemp1 - lemp0, lepopdif = lepop1 - lepop0)

p_a1b_c <- ggplot(wide_c, aes(x=year)) +
  geom_line(aes(y=lempdif), color="blue") +
  geom_line(aes(y=lepopdif), color="red", linetype="dashed") +
  scale_x_continuous(breaks=seq(1990,2015,5)) +
  labs(title="CBP", x="Year", y="Log employment difference") +
  theme_bw(base_size=9)

ggsave(file.path(OUT_F,"figureA1a_cbp.pdf"), p_a1a_c, width=5, height=4)
ggsave(file.path(OUT_F,"figureA1b_cbp.pdf"), p_a1b_c, width=5, height=4)
cat("Written figureA1a_cbp.pdf, figureA1b_cbp.pdf\n")

# ---- save CSV ----
write.csv(bind_rows(
  mutate(wide_q, source="qcew"),
  mutate(wide_c, source="cbp")
), file.path(OUT_F,"figureA1_data.csv"), row.names=FALSE)
cat("Written figureA1_data.csv\n")
