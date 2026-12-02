#!/usr/bin/env Rscript
# Port of tabA2.do — LP-DiD weight decomposition
suppressPackageStartupMessages({
  library(haven); library(dplyr); library(fixest)
})

INT   <- "/workspace/output/replication/codebase/JNRRes/out/intermediate_results"
OUT_T <- "/workspace/output/replication/codebase/JNRRes/out/tables"
dir.create(OUT_T, recursive=TRUE, showWarnings=FALSE)

# Decomposition for one dataset:
#   beta_pool = sum(omega_h * beta_h) + sum(kappa_h)
# omega_h  = sum( (1/m)*Dtilde*Dtilde_h ) / DEN
# kappa_h  = sum( (1/m)*Dtilde*u_h )      / DEN
# Dtilde   = e.c - within_mean(e.c | pair,year)  [pooled sample]
# Dtilde_h = e.c - within_mean(e.c | pair,year)  [horizon-h sample]
# u_h      = y_h_tilde - beta_h * Dtilde_h       (FWL residual)
#
# omega uses EARNINGS sample; same omega reused for employment (as in Stata)
run_decomp <- function(d, fr_name) {
  cat(sprintf("\n=== %s ===\n", fr_name))

  d <- d[d$event_combined == 1 | d$clean_control == 1, ]
  d <- d[!is.na(d$lepop75_dif), ]

  # m_i = number of non-missing post horizons (over employment difs 4..9)
  post_vars <- paste0("lepop75_dif", 4:9)
  d$m <- rowSums(!is.na(d[, post_vars, drop = FALSE]))

  # Pooled Dtilde: within (pair_id_num, year) demean of event_combined
  d <- d %>%
    group_by(pair_id_num, year) %>%
    mutate(Dtilde = event_combined - mean(event_combined)) %>%
    ungroup()
  DEN <- sum(d$Dtilde^2)
  cat(sprintf("  N=%d  DEN=%.6f\n", nrow(d), DEN))

  Hs <- 4:9
  bE <- bP <- om <- kapE <- kapP <- numeric(6)

  for (i in seq_along(Hs)) {
    h <- Hs[i]
    yv_e <- paste0("learn75_dif", h)
    yv_p <- paste0("lepop75_dif", h)

    # ---- Earnings horizon sample ----
    sel_e <- !is.na(d[[yv_e]])
    d_e <- d[sel_e, ]
    # Within-demean in earnings horizon sample
    d_e <- d_e %>%
      group_by(pair_id_num, year) %>%
      mutate(
        earn_tilde = .data[[yv_e]] - mean(.data[[yv_e]]),
        Dtilde_h   = event_combined - mean(event_combined)
      ) %>%
      ungroup()

    # feols for SE (coefficient matches manual OLS on demeaned data)
    fit_e <- feols(as.formula(paste0(yv_e, " ~ event_combined | pair_id_num^year")),
                   data = d_e, cluster = ~statefips, warn = FALSE, notes = FALSE)
    bE[i] <- coef(fit_e)["event_combined"]

    # omega_h: uses earnings-sample Dtilde_h and pooled Dtilde
    Dtilde_pool_e <- d$Dtilde[sel_e]
    m_e           <- d$m[sel_e]
    wnum_e <- (1 / m_e) * Dtilde_pool_e * d_e$Dtilde_h
    om[i] <- sum(wnum_e, na.rm = TRUE) / DEN

    # FWL residual: uh_e = earn_tilde - bE * Dtilde_h
    # Groups with Dtilde_h == 0 (singletons / no within-variation) are
    # excluded from e(sample) in Stata, so their kappa contribution is 0.
    uh_e <- d_e$earn_tilde - bE[i] * d_e$Dtilde_h
    uh_e[d_e$Dtilde_h == 0] <- 0
    knum_e <- (1 / m_e) * Dtilde_pool_e * uh_e
    kapE[i] <- sum(knum_e, na.rm = TRUE) / DEN

    # ---- Employment horizon sample ----
    sel_p <- !is.na(d[[yv_p]])
    d_p <- d[sel_p, ]
    d_p <- d_p %>%
      group_by(pair_id_num, year) %>%
      mutate(
        emp_tilde  = .data[[yv_p]] - mean(.data[[yv_p]]),
        Dtilde_h_p = event_combined - mean(event_combined)
      ) %>%
      ungroup()

    fit_p <- feols(as.formula(paste0(yv_p, " ~ event_combined | pair_id_num^year")),
                   data = d_p, cluster = ~statefips, warn = FALSE, notes = FALSE)
    bP[i] <- coef(fit_p)["event_combined"]

    Dtilde_pool_p <- d$Dtilde[sel_p]
    m_p           <- d$m[sel_p]
    uh_p <- d_p$emp_tilde - bP[i] * d_p$Dtilde_h_p
    uh_p[d_p$Dtilde_h_p == 0] <- 0
    knum_p <- (1 / m_p) * Dtilde_pool_p * uh_p
    kapP[i] <- sum(knum_p, na.rm = TRUE) / DEN

    cat(sprintf("  h=%d  bE=%.3f  bP=%.3f  om=%.3f  kapE=%.4f  kapP=%.4f\n",
                h, bE[i], bP[i], om[i], kapE[i], kapP[i]))
  }

  SUM_wb_e <- sum(om * bE)
  SUM_wb_p <- sum(om * bP)
  SUM_k_e  <- sum(kapE)
  SUM_k_p  <- sum(kapP)
  cat(sprintf("  Weighted avg:  bE=%.3f  bP=%.3f\n", SUM_wb_e, SUM_wb_p))
  cat(sprintf("  Cov. term:     kE=%.3f  kP=%.3f\n", SUM_k_e, SUM_k_p))

  list(bE = bE, bP = bP, om = om, kapE = kapE, kapP = kapP,
       SUM_wb_e = SUM_wb_e, SUM_wb_p = SUM_wb_p,
       SUM_k_e = SUM_k_e, SUM_k_p = SUM_k_p)
}

# ---- load four datasets ----
datasets <- list(
  qcew_msczes = read_dta(file.path(INT, "JNRR_qcew19_msczes.dta")),
  qcew_bcpes  = read_dta(file.path(INT, "JNRR_qcew19_bcpes.dta")),
  cbp_msczes  = read_dta(file.path(INT, "JNRR_cbp_msczes.dta")),
  cbp_bcpes   = read_dta(file.path(INT, "JNRR_cbp_bcpes.dta"))
)
datasets <- lapply(datasets, function(d) d %>% filter(control_total == 1))

titles <- c(
  qcew_msczes = "A. DRBS's QCEW -- MSCZ pairs sample",
  qcew_bcpes  = "B. DRBS's QCEW -- BC pairs sample",
  cbp_msczes  = "C. JNR's CBP -- MSCZ pairs sample",
  cbp_bcpes   = "D. JNR's CBP -- BC pairs sample"
)

results <- lapply(names(datasets), function(nm)
  run_decomp(datasets[[nm]], nm))
names(results) <- names(datasets)

# ---- write LaTeX ----
f <- file(file.path(OUT_T, "tabA2.tex"), open = "wt")
cat("\\begin{tabular}{@{\\extracolsep{0pt}}lcccc@{}}\n", file = f, append = FALSE)
cat("\\hline \\hline\n", file = f)
cat("\\centering\n", file = f)
cat("& \\multicolumn{2}{c}{\\textbf{Coefficient}} & \\multicolumn{2}{c}{\\textbf{Pooled-estimate weight}} \\\\\n", file = f)
cat("\\vspace{-0.55cm}\n", file = f)
cat("& & &  \\\\\n", file = f)
cat("\\cmidrule(l){2-3} \\cmidrule(l){4-5}\n", file = f)
cat("Year\t&\tLog earnings\t&\tLog emp. rate\t&\tWeight\t&\tCumulative\t\\\\\n", file = f)
cat("\\hline\n", file = f)
cat("\\vspace{-0.3cm}\n", file = f)
cat("\\\\\n", file = f)

fmt3 <- function(x) formatC(round(x, 3), format = "f", digits = 3)

for (nm in names(results)) {
  r <- results[[nm]]
  tt <- titles[[nm]]
  cat(sprintf(" \\multicolumn{5}{@{\\extracolsep{\\fill}}l}{\\textcolor{ChadRed}{\\underline{\\textbf{\\emph{%s}}}}} \\\\\n", tt), file = f)
  cat("\\vspace{-0.35cm}\t\t\t\t\t\t\t\t\t\t\\\\\n", file = f)

  CUM <- 0
  for (i in 1:6) {
    yr <- i - 1
    CUM <- CUM + r$om[i]
    cat(sprintf("%d\t&\t%s\t\t\t&\t%s\t&\t%s\t&\t%s\t\\\\\n",
                yr, fmt3(r$bE[i]), fmt3(r$bP[i]), fmt3(r$om[i]), fmt3(CUM)), file = f)
  }
  cat(sprintf("Weighted avg. & %s & %s &  &  \\\\\n",
              fmt3(r$SUM_wb_e), fmt3(r$SUM_wb_p)), file = f)
  cat(sprintf("Cov. term & %s & %s &  &  \\\\\n",
              fmt3(r$SUM_k_e), fmt3(r$SUM_k_p)), file = f)
  cat("\\vspace{-0.1cm}  \\\\\n", file = f)
}

cat(" \\hline\\hline\n", file = f)
cat(" \\end{tabular}\n", file = f)
close(f)
cat("Written tabA2.tex\n")

# ---- also write CSV for grading ----
Hs <- 4:9
rows <- list()
for (nm in names(results)) {
  r <- results[[nm]]
  for (i in 1:6) {
    rows[[length(rows)+1]] <- data.frame(
      frame = nm, year = as.character(i-1), h = Hs[i],
      bE = r$bE[i], bP = r$bP[i], om = r$om[i],
      kapE = r$kapE[i], kapP = r$kapP[i],
      stringsAsFactors = FALSE
    )
  }
  rows[[length(rows)+1]] <- data.frame(
    frame = nm, year = "wavg", h = NA,
    bE = r$SUM_wb_e, bP = r$SUM_wb_p, om = NA,
    kapE = r$SUM_k_e, kapP = r$SUM_k_p,
    stringsAsFactors = FALSE
  )
}
out_df <- bind_rows(rows)
write.csv(out_df, file.path(OUT_T, "tabA2.csv"), row.names = FALSE)
cat("Written tabA2.csv\n")
