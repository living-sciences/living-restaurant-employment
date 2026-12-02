#!/usr/bin/env Rscript -I
# E2: Continuous arm (pair-period elasticity design) on extended panels.
# Also builds DRBS rolling-start-year figure.
# Specification: pool all event years; regress lemp75_dif on lmw_dif
# with pair×year FE, state clustering (DRBS pooled/elasticity spec).

suppressPackageStartupMessages({
  library(fixest); library(dplyr); library(ggplot2)
})

WS  <- "/workspace/eval/followup/007-002b-residuals/workspace"
OUT <- "/workspace/eval/followup/007-002b-residuals/results"
FIG <- "/workspace/eval/followup/007-002b-residuals/results/figures"
dir.create(OUT, showWarnings=FALSE, recursive=TRUE)
dir.create(FIG, showWarnings=FALSE, recursive=TRUE)

cat("Loading event datasets...\n")
cbp_bcp   <- read.csv(file.path("/workspace/eval/followup/007-002b-residuals/results", "events_cbp_bcp_2023.csv"),  stringsAsFactors=FALSE)
cbp_mscz  <- read.csv(file.path("/workspace/eval/followup/007-002b-residuals/results", "events_cbp_mscz_2023.csv"), stringsAsFactors=FALSE)
qcew_bcp  <- read.csv(file.path("/workspace/eval/followup/007-002b-residuals/results", "events_qcew_bcp_2025.csv"), stringsAsFactors=FALSE)
qcew_mscz <- read.csv(file.path("/workspace/eval/followup/007-002b-residuals/results", "events_qcew_mscz_2025.csv"),stringsAsFactors=FALSE)

for (nm in c("cbp_bcp","cbp_mscz","qcew_bcp","qcew_mscz")) {
  df <- get(nm)
  df$year       <- as.integer(df$year)
  df$statefips  <- as.integer(df$statefips)
  df$pair_id_num <- as.numeric(df$pair_id_num)
  if (!"emp75" %in% names(df)) df$emp75 <- df$annual_avg_emplvl75
  assign(nm, df)
}

# ============================================================
# E2: Pooled elasticity per panel
# ============================================================
# Use _dif variables (pooled post-period average) rather than horizon-specific
# Following DRBS: use lemp75_dif and lmw_dif (pooled post-period mean)
run_e2 <- function(df, label) {
  df <- df %>% filter(!is.na(lemp75_dif), !is.na(lmw_dif), !is.na(pair_id_num))

  tryCatch({
    fit <- feols(lemp75_dif ~ lmw_dif | pair_id_num^year,
                 data=df, cluster=~statefips, warn=FALSE, notes=FALSE)
    s <- summary(fit)
    beta  <- coef(fit)["lmw_dif"]
    se_v  <- se(fit, cluster=~statefips)["lmw_dif"]
    cat(sprintf("  %s: beta=%.4f se=%.4f n=%d clusters=%d\n",
                label, beta, se_v, nobs(fit),
                length(unique(df$statefips[!is.na(df$statefips)]))))
    list(label=label, beta=beta, se=se_v, n=nobs(fit),
         ci95_lo=beta-1.96*se_v, ci95_hi=beta+1.96*se_v)
  }, error=function(e) {
    cat("  Error in", label, ":", conditionMessage(e), "\n")
    list(label=label, beta=NA, se=NA, n=NA, ci95_lo=NA, ci95_hi=NA)
  })
}

cat("=== E2: Pooled elasticity ===\n")
e2_results <- list(
  run_e2(cbp_bcp,   "CBP-2023 BCP"),
  run_e2(cbp_mscz,  "CBP-2023 MSCZ"),
  run_e2(qcew_bcp,  "QCEW-2025 BCP"),
  run_e2(qcew_mscz, "QCEW-2025 MSCZ")
)
e2_df <- bind_rows(lapply(e2_results, as.data.frame))
write.csv(e2_df, file.path(OUT, "e2_elasticity.csv"), row.names=FALSE)
cat("Saved e2_elasticity.csv\n")

# ============================================================
# DRBS rolling-start-year figure
# (Restrict sample to events starting from start_year onwards;
#  show how beta_pooled changes as start_year increases)
# ============================================================
cat("\n=== DRBS rolling-start-year figure ===\n")

run_rolling <- function(df, label, start_years) {
  results <- lapply(start_years, function(sy) {
    df_sub <- df %>% filter(year >= sy)
    df_sub <- df_sub %>% filter(!is.na(lemp75_dif), !is.na(lmw_dif), !is.na(pair_id_num))
    if (nrow(df_sub) < 100) return(NULL)
    tryCatch({
      fit <- feols(lemp75_dif ~ lmw_dif | pair_id_num^year,
                   data=df_sub, cluster=~statefips, warn=FALSE, notes=FALSE)
      beta <- coef(fit)["lmw_dif"]
      se_v <- se(fit, cluster=~statefips)["lmw_dif"]
      data.frame(start_year=sy, beta=beta, se=se_v, n=nobs(fit),
                 ci95_lo=beta-1.96*se_v, ci95_hi=beta+1.96*se_v,
                 label=label)
    }, error=function(e) NULL)
  })
  bind_rows(Filter(Negate(is.null), results))
}

# CBP and QCEW rolling start years
cbp_sy  <- seq(1990, 2015, by=1)
qcew_sy <- seq(1990, 2017, by=1)

rolling_cbp_bcp   <- run_rolling(cbp_bcp,  "CBP-2023 BCP",   cbp_sy)
rolling_cbp_mscz  <- run_rolling(cbp_mscz, "CBP-2023 MSCZ",  cbp_sy)
rolling_qcew_bcp  <- run_rolling(qcew_bcp,  "QCEW-2025 BCP",  qcew_sy)
rolling_qcew_mscz <- run_rolling(qcew_mscz, "QCEW-2025 MSCZ", qcew_sy)

rolling_all <- bind_rows(rolling_cbp_bcp, rolling_cbp_mscz,
                          rolling_qcew_bcp, rolling_qcew_mscz)
write.csv(rolling_all, file.path(OUT, "e2_rolling_start.csv"), row.names=FALSE)
cat("Saved e2_rolling_start.csv:", nrow(rolling_all), "rows\n")

# Figure
p_roll <- ggplot(rolling_all, aes(x=start_year, y=beta, color=label, fill=label)) +
  geom_hline(yintercept=0, linetype="dashed", color="gray50") +
  geom_ribbon(aes(ymin=ci95_lo, ymax=ci95_hi), alpha=0.15, color=NA) +
  geom_line(linewidth=1) +
  geom_point(size=1.5) +
  scale_color_manual(values=c("CBP-2023 BCP"="#2166ac","CBP-2023 MSCZ"="#4393c3",
                               "QCEW-2025 BCP"="#d6604d","QCEW-2025 MSCZ"="#f4a582")) +
  scale_fill_manual( values=c("CBP-2023 BCP"="#2166ac","CBP-2023 MSCZ"="#4393c3",
                               "QCEW-2025 BCP"="#d6604d","QCEW-2025 MSCZ"="#f4a582")) +
  labs(title="Pooled elasticity by rolling sample start year",
       subtitle="Dependent var: lemp75_dif; RHS: lmw_dif; FE: pair×year; cluster: state",
       x="Sample start year", y="Elasticity estimate (beta)", color="Panel", fill="Panel") +
  theme_bw(base_size=12) +
  theme(panel.grid.minor=element_blank(), legend.position="bottom")

ggsave(file.path(FIG, "fig_e2_rolling_start.pdf"), p_roll, width=10, height=6)
cat("Figure saved: fig_e2_rolling_start.pdf\n")

cat("\n=== DONE: 07_e2_continuous.R ===\n")
