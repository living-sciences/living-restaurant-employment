#!/usr/bin/env Rscript
# Port of figureD1.do — Sample overlap counts (Venn diagram)
suppressPackageStartupMessages({
  library(haven); library(dplyr); library(tidyr)
})

CLEAN <- "/workspace/repo/DRBS/data/clean"
OUT_T <- "/workspace/output/replication/codebase/JNRRes/out/tables"
dir.create(OUT_T, recursive=TRUE, showWarnings=FALSE)

# QCEW county-pairs (year 1990, 2000, 2016) — keep unique year/pair_id/countyfips
qcew <- read_dta(file.path(CLEAN,"qcew/bcp_sample.dta")) %>%
  filter(year %in% c(1990,2000,2016)) %>%
  select(year, pair_id, countyfips) %>%
  distinct(year, pair_id, countyfips) %>%
  mutate(qcew = 1L, pair_id = as.character(pair_id),
         countyfips = as.integer(countyfips))

# CBP county-pairs — keep unique year/pair_id/countyfips
cbp <- read_dta(file.path(CLEAN,"cbp/bcp_sample.dta")) %>%
  filter(year %in% c(1990,2000,2016)) %>%
  select(year, pair_id=countypair_id, countyfips=county, popcbp=pop) %>%
  distinct(year, pair_id, countyfips) %>%
  mutate(pair_id = as.character(pair_id), countyfips = as.integer(countyfips))

# Merge CBP with QCEW on year × pair_id × countyfips
merged <- cbp %>%
  left_join(qcew, by=c("year","pair_id","countyfips")) %>%
  mutate(qcew = if_else(is.na(qcew), 0L, qcew))

# Collapse to pair_id × countyfips: max(qcew) across years
county_df <- merged %>%
  group_by(pair_id, countyfips) %>%
  summarise(qcew = max(qcew, na.rm=TRUE), .groups="drop")

# Merge 2002 population data
pop_df <- read_dta(file.path(CLEAN,"other/county_pop_15_64.dta")) %>%
  filter(year == 2002) %>%
  select(countyfips, pop)

county_df <- county_df %>%
  inner_join(pop_df, by="countyfips")

# Classify counties:
# ind = 0: non-QCEW
# ind = 1: QCEW but pairs with non-QCEW
# ind = 2: QCEW, only pairs with QCEW
county_df <- county_df %>%
  group_by(countyfips) %>%
  mutate(minqcew = min(qcew), maxqcew = max(qcew)) %>%
  ungroup() %>%
  mutate(ind = minqcew + maxqcew)

# A, B, C type counts (by county)
county_unique <- county_df %>%
  distinct(countyfips, ind, pop) %>%
  mutate(type = case_when(ind==0~"A", ind==1~"B", ind==2~"C"))

county_summary <- county_unique %>%
  group_by(type) %>%
  summarise(countycount=n(), pop=sum(pop), .groups="drop") %>%
  mutate(ratio = pop / sum(pop))

cat("\n=== County counts by type (A=non-QCEW, B=QCEW pairs with non-QCEW, C=QCEW pairs with QCEW) ===\n")
print(as.data.frame(county_summary))

# Pair type counts (AA, AB, BB, BC, CC)
pair_df <- county_df %>%
  group_by(pair_id) %>%
  summarise(pairtype = sum(ind), .groups="drop") %>%
  mutate(pairtypel = case_when(
    pairtype==0~"AA", pairtype==1~"AB", pairtype==2~"BB",
    pairtype==3~"BC", pairtype==4~"CC", TRUE~"other"
  ))

pair_summary <- pair_df %>%
  group_by(pairtypel) %>%
  summarise(paircount=n(), .groups="drop")

cat("\n=== Pair counts by type ===\n")
print(as.data.frame(pair_summary))

# Save CSV
write.csv(county_summary, file.path(OUT_T,"figureD1_county.csv"), row.names=FALSE)
write.csv(pair_summary,   file.path(OUT_T,"figureD1_pairs.csv"),  row.names=FALSE)
cat("Written figureD1_county.csv, figureD1_pairs.csv\n")
