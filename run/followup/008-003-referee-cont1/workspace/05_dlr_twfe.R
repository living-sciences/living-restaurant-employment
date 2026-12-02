#!/usr/bin/env Rscript
# Item 5b: DLR 2010 TWFE regression
# Two-way FE panel regression on full county-pair panel
# lemp75 ~ lmw | pair_id_num + year (pair FE + year FE)
# DLR uses the full panel (not stacked events), county pairs, annual data

suppressPackageStartupMessages({
  library(fixest); library(dplyr)
})

WS  <- "/workspace/eval/followup/007-002b-residuals/workspace/data"
OUT <- "/workspace/eval/followup/008-003-referee-cont1/results"

cat("Loading CBP BCP panel...\n")
cbp <- read.csv(file.path(WS, "cbp_bcp_extended_1990_2023.csv"), stringsAsFactors=FALSE)
cat("Rows:", nrow(cbp), "pairs:", length(unique(cbp$pair_id_num)),
    "years:", range(cbp$year), "\n")

# Clean: require non-NA lemp75 and lmw
cbp <- cbp %>% filter(!is.na(lemp75), !is.na(lmw), !is.na(pair_id_num), !is.na(year))
cat("After NA filter:", nrow(cbp), "rows\n")

# DLR TWFE: lemp75 ~ lmw | pair_id_num + year
# State-level clustering
cat("Running DLR TWFE (CBP BCP border pairs, 1990-2023)...\n")
t0 <- proc.time()
fit_cbp <- feols(lemp75 ~ lmw | pair_id_num + year, data=cbp,
                 cluster=~statefips, warn=FALSE, notes=FALSE)
t1 <- proc.time()
cat("Runtime:", round((t1-t0)[3], 1), "sec\n")

coef_cbp <- coef(fit_cbp)["lmw"]
se_cbp   <- se(fit_cbp, cluster=~statefips)["lmw"]
n_cbp    <- nobs(fit_cbp)

cat(sprintf("CBP BCP DLR TWFE: beta=%.4f, SE=%.4f, n=%d\n", coef_cbp, se_cbp, n_cbp))

# QCEW BCP panel
cat("\nLoading QCEW BCP panel...\n")
qcew <- read.csv(file.path(WS, "qcew_bcp_extended_1990_2025.csv"), stringsAsFactors=FALSE)
cat("Rows:", nrow(qcew), "\n")
qcew <- qcew %>% filter(!is.na(lemp75), !is.na(lmw), !is.na(pair_id_num), !is.na(year))
cat("After NA filter:", nrow(qcew), "rows\n")

cat("Running DLR TWFE (QCEW BCP border pairs, 1990-2025)...\n")
t0 <- proc.time()
fit_qcew <- feols(lemp75 ~ lmw | pair_id_num + year, data=qcew,
                  cluster=~statefips, warn=FALSE, notes=FALSE)
t1 <- proc.time()
cat("Runtime:", round((t1-t0)[3], 1), "sec\n")

coef_qcew <- coef(fit_qcew)["lmw"]
se_qcew   <- se(fit_qcew, cluster=~statefips)["lmw"]
n_qcew    <- nobs(fit_qcew)

cat(sprintf("QCEW BCP DLR TWFE: beta=%.4f, SE=%.4f, n=%d\n", coef_qcew, se_qcew, n_qcew))

# Save results
dlr_results <- data.frame(
  label   = c("CBP BCP DLR TWFE 1990-2023", "QCEW BCP DLR TWFE 1990-2025"),
  design  = c("BCP county-pair", "BCP county-pair"),
  method  = c("pair FE + year FE (DLR 2010 TWFE)", "pair FE + year FE (DLR 2010 TWFE)"),
  beta    = c(coef_cbp, coef_qcew),
  se      = c(se_cbp, se_qcew),
  ci95_lo = c(coef_cbp - 1.96*se_cbp, coef_qcew - 1.96*se_qcew),
  ci95_hi = c(coef_cbp + 1.96*se_cbp, coef_qcew + 1.96*se_qcew),
  n_obs   = c(n_cbp, n_qcew),
  note    = c("Panel levels regression; compare to E2 event-stacked continuous design",
              "Panel levels regression")
)

write.csv(dlr_results, file.path(OUT, "dlr_twfe_row.csv"), row.names=FALSE)
cat("\nSaved dlr_twfe_row.csv\n")
print(dlr_results[, c("label","beta","se","ci95_lo","ci95_hi","n_obs")])

cat("\n=== DONE: 05_dlr_twfe.R ===\n")
