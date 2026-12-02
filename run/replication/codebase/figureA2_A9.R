#!/usr/bin/env Rscript
# Port of figureA2.do through figureA9.do (excluding A6 — complex 20-industry)
# All figures follow the same event-study pattern:
#   9 (or 14 for A7) regressions per frame × var × weight
#   dif3 = 0 (omitted), or dif9 = 0 for extended A7
suppressPackageStartupMessages({
  library(haven); library(dplyr); library(fixest); library(ggplot2); library(gridExtra)
})

INT   <- "/workspace/output/replication/codebase/JNRRes/out/intermediate_results"
OUT_F <- "/workspace/output/replication/codebase/JNRRes/out/figures"
dir.create(OUT_F, recursive=TRUE, showWarnings=FALSE)

# ---- Generic event-study regression runner ----
# Returns data frame: frame, var, weight, dif, coef, lo95, hi95
run_es <- function(d, frame_name, vars, n_dif, omit_dif, weights_col=NULL, weight_label="uw") {
  sel <- d$event_combined==1 | d$clean_control==1
  dsub <- d[sel,]
  if (!is.null(weights_col)) {
    wts <- as.numeric(dsub[[weights_col]])
  } else {
    wts <- NULL
  }
  d2 <- dsub %>% mutate(pair_id_num=factor(pair_id_num), year=factor(year))

  out <- list()
  for (v in vars) {
    coefs <- lo95 <- hi95 <- rep(NA_real_, n_dif)
    for (i in seq_len(n_dif)) {
      if (i == omit_dif) {
        coefs[i] <- 0; lo95[i] <- 0; hi95[i] <- 0; next
      }
      yv <- paste0(v, "_dif", i)
      if (!yv %in% names(d2) || sum(!is.na(d2[[yv]])) < 5) next
      fml <- as.formula(paste0(yv, " ~ event_combined | pair_id_num^year"))
      fit <- tryCatch(
        if (!is.null(wts))
          feols(fml, data=d2[!is.na(d2[[yv]]),], weights=wts[!is.na(d2[[yv]])],
                cluster=~statefips, warn=FALSE, notes=FALSE)
        else
          feols(fml, data=d2[!is.na(d2[[yv]]),], cluster=~statefips, warn=FALSE, notes=FALSE),
        error=function(e) NULL
      )
      if (is.null(fit)) next
      ct <- coeftable(fit)
      coefs[i] <- ct["event_combined","Estimate"]
      se_i     <- ct["event_combined","Std. Error"]
      lo95[i]  <- coefs[i] - 1.96*se_i
      hi95[i]  <- coefs[i] + 1.96*se_i
    }
    out[[paste(v,weight_label,sep="_")]] <- data.frame(
      frame=frame_name, var=v, weight=weight_label,
      dif=1:n_dif, coef=coefs, lo95=lo95, hi95=hi95
    )
  }
  bind_rows(out)
}

# ---- Generic figure plotter (UW + W on same panel) ----
make_es_plot <- function(df, panel_title, et_lo, et_hi) {
  df_uw <- df[df$weight=="uw",]
  df_w  <- df[df$weight=="w",]
  df_uw$et_x <- df_uw$dif_et - 0.1
  df_w$et_x  <- df_w$dif_et  + 0.1

  p <- ggplot() +
    geom_hline(yintercept=0, linetype="dashed", linewidth=0.4) +
    geom_errorbar(data=df_uw, aes(x=et_x, ymin=lo95, ymax=hi95), width=0.15, color="#4472C4", alpha=0.5) +
    geom_line(data=df_uw, aes(x=et_x, y=coef), color="#4472C4") +
    geom_point(data=df_uw, aes(x=et_x, y=coef), shape=21, fill="white", color="#4472C4", size=1.5) +
    geom_errorbar(data=df_w, aes(x=et_x, ymin=lo95, ymax=hi95), width=0.15, color="#C0504D", alpha=0.5) +
    geom_line(data=df_w, aes(x=et_x, y=coef), color="#C0504D") +
    geom_point(data=df_w, aes(x=et_x, y=coef), shape=23, fill="white", color="#C0504D", size=1.5) +
    scale_x_continuous(breaks=seq(et_lo, et_hi, 1)) +
    labs(title=panel_title, x="Years around MW increase event", y=NULL) +
    theme_bw(base_size=8) +
    theme(plot.title=element_text(size=7, face="bold"))
  p
}

# ---- Single-weight figure plotter (UW only) ----
make_es_plot_uw <- function(df, panel_title, et_lo, et_hi) {
  p <- ggplot(df[df$weight=="uw",], aes(x=dif_et, y=coef)) +
    geom_hline(yintercept=0, linetype="dashed", linewidth=0.4) +
    geom_errorbar(aes(ymin=lo95, ymax=hi95), width=0.2, color="#4472C4", alpha=0.5) +
    geom_line(color="#4472C4") +
    geom_point(shape=21, fill="white", color="#4472C4", size=1.5) +
    scale_x_continuous(breaks=seq(et_lo, et_hi, 1)) +
    labs(title=panel_title, x="Years around MW increase event", y=NULL) +
    theme_bw(base_size=8) +
    theme(plot.title=element_text(size=7, face="bold"))
  p
}

# ---- Helper: event-time from dif index ----
dif_to_et <- function(dif, omit_dif) dif - omit_dif - 1

# ============================================================
# FIGURE A2: QCEW19 msczes + bcpes
# ============================================================
cat("--- figureA2 ---\n")
{
  frames2 <- list(
    mscz = read_dta(file.path(INT,"JNRR_qcew19_msczes.dta")) %>% filter(control_total==1),
    bcp  = read_dta(file.path(INT,"JNRR_qcew19_bcpes.dta"))  %>% filter(control_total==1)
  )
  vars2 <- c("lmw","learn75","lepop75")
  all_res2 <- list()
  for (nm in names(frames2)) {
    r_uw <- run_es(frames2[[nm]], nm, vars2, 9, 3, NULL, "uw")
    r_w  <- run_es(frames2[[nm]], nm, vars2, 9, 3, "pop", "w")
    all_res2[[nm]] <- bind_rows(r_uw, r_w)
  }
  es2 <- bind_rows(all_res2) %>% mutate(dif_et = dif_to_et(dif, 3))
  write.csv(es2, file.path(OUT_F,"figureA2_data.csv"), row.names=FALSE)

  panels <- list(
    make_es_plot(es2[es2$frame=="mscz" & es2$var=="lmw",],    "A. Log Minimum Wage (MSCZ pairs sample)", -3, 5),
    make_es_plot(es2[es2$frame=="bcp"  & es2$var=="lmw",],    "B. Log Minimum Wage (BC pairs sample)",   -3, 5),
    make_es_plot(es2[es2$frame=="mscz" & es2$var=="learn75",],"C. Log Earnings (MSCZ pairs sample)",     -3, 5),
    make_es_plot(es2[es2$frame=="bcp"  & es2$var=="learn75",],"D. Log Earnings (BC pairs sample)",       -3, 5),
    make_es_plot(es2[es2$frame=="mscz" & es2$var=="lepop75",],"E. Log Employment Rate (MSCZ pairs sample)", -3, 5),
    make_es_plot(es2[es2$frame=="bcp"  & es2$var=="lepop75",],"F. Log Employment Rate (BC pairs sample)",   -3, 5)
  )
  pdf(file.path(OUT_F,"figureA2.pdf"), width=7, height=8)
  grid.arrange(grobs=panels, nrow=3); dev.off()
  cat("Written figureA2.pdf + figureA2_data.csv\n")
}

# ============================================================
# FIGURE A3: CBP msczes + bcpes
# ============================================================
cat("--- figureA3 ---\n")
{
  frames3 <- list(
    mscz = read_dta(file.path(INT,"JNRR_cbp_msczes.dta")) %>% filter(control_total==1),
    bcp  = read_dta(file.path(INT,"JNRR_cbp_bcpes.dta"))  %>% filter(control_total==1)
  )
  all_res3 <- list()
  for (nm in names(frames3)) {
    r_uw <- run_es(frames3[[nm]], nm, c("lmw","learn75","lepop75"), 9, 3, NULL, "uw")
    r_w  <- run_es(frames3[[nm]], nm, c("lmw","learn75","lepop75"), 9, 3, "pop", "w")
    all_res3[[nm]] <- bind_rows(r_uw, r_w)
  }
  es3 <- bind_rows(all_res3) %>% mutate(dif_et = dif_to_et(dif, 3))
  write.csv(es3, file.path(OUT_F,"figureA3_data.csv"), row.names=FALSE)

  panels <- list(
    make_es_plot(es3[es3$frame=="mscz" & es3$var=="lmw",],    "A. Log Minimum Wage (MSCZ pairs sample)", -3, 5),
    make_es_plot(es3[es3$frame=="bcp"  & es3$var=="lmw",],    "B. Log Minimum Wage (BC pairs sample)",   -3, 5),
    make_es_plot(es3[es3$frame=="mscz" & es3$var=="learn75",],"C. Log Earnings (MSCZ pairs sample)",     -3, 5),
    make_es_plot(es3[es3$frame=="bcp"  & es3$var=="learn75",],"D. Log Earnings (BC pairs sample)",       -3, 5),
    make_es_plot(es3[es3$frame=="mscz" & es3$var=="lepop75",],"E. Log Employment Rate (MSCZ pairs sample)", -3, 5),
    make_es_plot(es3[es3$frame=="bcp"  & es3$var=="lepop75",],"F. Log Employment Rate (BC pairs sample)",   -3, 5)
  )
  pdf(file.path(OUT_F,"figureA3.pdf"), width=7, height=8)
  grid.arrange(grobs=panels, nrow=3); dev.off()
  cat("Written figureA3.pdf + figureA3_data.csv\n")
}

# ============================================================
# FIGURE A4: CBP msczes_00 (8 difs) + bcpes_00 (9 difs)
# ============================================================
cat("--- figureA4 ---\n")
{
  frame_mscz <- read_dta(file.path(INT,"JNRR_cbp_msczes_00.dta")) %>% filter(control_total==1)
  frame_bcp  <- read_dta(file.path(INT,"JNRR_cbp_bcpes_00.dta"))  %>% filter(control_total==1)

  r_mscz_uw <- run_es(frame_mscz, "mscz", c("lmw","learn75","lepop75"), 8, 3, NULL, "uw")
  r_mscz_w  <- run_es(frame_mscz, "mscz", c("lmw","learn75","lepop75"), 8, 3, "pop", "w")
  r_bcp_uw  <- run_es(frame_bcp,  "bcp",  c("lmw","learn75","lepop75"), 9, 3, NULL, "uw")
  r_bcp_w   <- run_es(frame_bcp,  "bcp",  c("lmw","learn75","lepop75"), 9, 3, "pop", "w")

  es4 <- bind_rows(r_mscz_uw, r_mscz_w, r_bcp_uw, r_bcp_w) %>%
           mutate(dif_et = dif_to_et(dif, 3))
  write.csv(es4, file.path(OUT_F,"figureA4_data.csv"), row.names=FALSE)

  panels <- list(
    make_es_plot(es4[es4$frame=="mscz" & es4$var=="lmw",],    "A. Log Minimum Wage (MSCZ pairs sample)", -3, 5),
    make_es_plot(es4[es4$frame=="bcp"  & es4$var=="lmw",],    "B. Log Minimum Wage (BC pairs sample)",   -3, 5),
    make_es_plot(es4[es4$frame=="mscz" & es4$var=="learn75",],"C. Log Earnings (MSCZ pairs sample)",     -3, 5),
    make_es_plot(es4[es4$frame=="bcp"  & es4$var=="learn75",],"D. Log Earnings (BC pairs sample)",       -3, 5),
    make_es_plot(es4[es4$frame=="mscz" & es4$var=="lepop75",],"E. Log Employment Rate (MSCZ pairs sample)", -3, 5),
    make_es_plot(es4[es4$frame=="bcp"  & es4$var=="lepop75",],"F. Log Employment Rate (BC pairs sample)",   -3, 5)
  )
  pdf(file.path(OUT_F,"figureA4.pdf"), width=7, height=8)
  grid.arrange(grobs=panels, nrow=3); dev.off()
  cat("Written figureA4.pdf + figureA4_data.csv\n")
}

# ============================================================
# FIGURE A5: CBP msczfull + bcpfull
# ============================================================
cat("--- figureA5 ---\n")
{
  frames5 <- list(
    mscz = read_dta(file.path(INT,"JNRR_cbp_msczfull.dta")) %>% filter(control_total==1),
    bcp  = read_dta(file.path(INT,"JNRR_cbp_bcpfull.dta"))  %>% filter(control_total==1)
  )
  all_res5 <- list()
  for (nm in names(frames5)) {
    r_uw <- run_es(frames5[[nm]], nm, c("lmw","learn75","lepop75"), 9, 3, NULL, "uw")
    r_w  <- run_es(frames5[[nm]], nm, c("lmw","learn75","lepop75"), 9, 3, "pop", "w")
    all_res5[[nm]] <- bind_rows(r_uw, r_w)
  }
  es5 <- bind_rows(all_res5) %>% mutate(dif_et = dif_to_et(dif, 3))
  write.csv(es5, file.path(OUT_F,"figureA5_data.csv"), row.names=FALSE)

  panels <- list(
    make_es_plot(es5[es5$frame=="mscz" & es5$var=="lmw",],    "A. Log Minimum Wage (MSCZ pairs sample)", -3, 5),
    make_es_plot(es5[es5$frame=="bcp"  & es5$var=="lmw",],    "B. Log Minimum Wage (BC pairs sample)",   -3, 5),
    make_es_plot(es5[es5$frame=="mscz" & es5$var=="learn75",],"C. Log Earnings (MSCZ pairs sample)",     -3, 5),
    make_es_plot(es5[es5$frame=="bcp"  & es5$var=="learn75",],"D. Log Earnings (BC pairs sample)",       -3, 5),
    make_es_plot(es5[es5$frame=="mscz" & es5$var=="lepop75",],"E. Log Employment Rate (MSCZ pairs sample)", -3, 5),
    make_es_plot(es5[es5$frame=="bcp"  & es5$var=="lepop75",],"F. Log Employment Rate (BC pairs sample)",   -3, 5)
  )
  pdf(file.path(OUT_F,"figureA5.pdf"), width=7, height=8)
  grid.arrange(grobs=panels, nrow=3); dev.off()
  cat("Written figureA5.pdf + figureA5_data.csv\n")
}

# ============================================================
# FIGURE A7: CBP extpre msczes + bcpes (14 difs, omit=9, UW only)
# ============================================================
cat("--- figureA7 ---\n")
{
  frames7 <- list(
    mscz = read_dta(file.path(INT,"JNRR_cbp_msczes_extpre.dta")) %>% filter(control_total==1),
    bcp  = read_dta(file.path(INT,"JNRR_cbp_bcpes_extpre.dta"))  %>% filter(control_total==1)
  )
  all_res7 <- list()
  for (nm in names(frames7)) {
    r_uw <- run_es(frames7[[nm]], nm, c("lmw","learn75","lepop75"), 14, 9, NULL, "uw")
    all_res7[[nm]] <- r_uw
  }
  es7 <- bind_rows(all_res7) %>% mutate(dif_et = dif_to_et(dif, 9))
  write.csv(es7, file.path(OUT_F,"figureA7_data.csv"), row.names=FALSE)

  panels <- list(
    make_es_plot_uw(es7[es7$frame=="mscz" & es7$var=="lmw",],    "A. Log Minimum Wage (MSCZ pairs sample)", -8, 5),
    make_es_plot_uw(es7[es7$frame=="bcp"  & es7$var=="lmw",],    "B. Log Minimum Wage (BC pairs sample)",   -8, 5),
    make_es_plot_uw(es7[es7$frame=="mscz" & es7$var=="learn75",],"C. Log Earnings (MSCZ pairs sample)",     -8, 5),
    make_es_plot_uw(es7[es7$frame=="bcp"  & es7$var=="learn75",],"D. Log Earnings (BC pairs sample)",       -8, 5),
    make_es_plot_uw(es7[es7$frame=="mscz" & es7$var=="lepop75",],"E. Log Employment Rate (MSCZ pairs sample)", -8, 5),
    make_es_plot_uw(es7[es7$frame=="bcp"  & es7$var=="lepop75",],"F. Log Employment Rate (BC pairs sample)",   -8, 5)
  )
  pdf(file.path(OUT_F,"figureA7.pdf"), width=7, height=8)
  grid.arrange(grobs=panels, nrow=3); dev.off()
  cat("Written figureA7.pdf + figureA7_data.csv\n")
}

# ============================================================
# FIGURE A8: CBP common pairs (cbpss)
# ============================================================
cat("--- figureA8 ---\n")
{
  frames8 <- list(
    mscz = read_dta(file.path(INT,"JNRR_cbpss_msczes.dta")) %>% filter(control_total==1),
    bcp  = read_dta(file.path(INT,"JNRR_cbpss_bcpes.dta"))  %>% filter(control_total==1)
  )
  all_res8 <- list()
  for (nm in names(frames8)) {
    r_uw <- run_es(frames8[[nm]], nm, c("lmw","learn75","lepop75"), 9, 3, NULL, "uw")
    r_w  <- run_es(frames8[[nm]], nm, c("lmw","learn75","lepop75"), 9, 3, "pop", "w")
    all_res8[[nm]] <- bind_rows(r_uw, r_w)
  }
  es8 <- bind_rows(all_res8) %>% mutate(dif_et = dif_to_et(dif, 3))
  write.csv(es8, file.path(OUT_F,"figureA8_data.csv"), row.names=FALSE)

  panels <- list(
    make_es_plot(es8[es8$frame=="mscz" & es8$var=="lmw",],    "A. Log Minimum Wage (MSCZ pairs sample)", -3, 5),
    make_es_plot(es8[es8$frame=="bcp"  & es8$var=="lmw",],    "B. Log Minimum Wage (BC pairs sample)",   -3, 5),
    make_es_plot(es8[es8$frame=="mscz" & es8$var=="learn75",],"C. Log Earnings (MSCZ pairs sample)",     -3, 5),
    make_es_plot(es8[es8$frame=="bcp"  & es8$var=="learn75",],"D. Log Earnings (BC pairs sample)",       -3, 5),
    make_es_plot(es8[es8$frame=="mscz" & es8$var=="lepop75",],"E. Log Employment Rate (MSCZ pairs sample)", -3, 5),
    make_es_plot(es8[es8$frame=="bcp"  & es8$var=="lepop75",],"F. Log Employment Rate (BC pairs sample)",   -3, 5)
  )
  pdf(file.path(OUT_F,"figureA8.pdf"), width=7, height=8)
  grid.arrange(grobs=panels, nrow=3); dev.off()
  cat("Written figureA8.pdf + figureA8_data.csv\n")
}

# ============================================================
# FIGURE A9: QCEW common pairs (qcewss)
# ============================================================
cat("--- figureA9 ---\n")
{
  frames9 <- list(
    mscz = read_dta(file.path(INT,"JNRR_qcewss_msczes.dta")) %>% filter(control_total==1),
    bcp  = read_dta(file.path(INT,"JNRR_qcewss_bcpes.dta"))  %>% filter(control_total==1)
  )
  all_res9 <- list()
  for (nm in names(frames9)) {
    r_uw <- run_es(frames9[[nm]], nm, c("lmw","learn75","lepop75"), 9, 3, NULL, "uw")
    r_w  <- run_es(frames9[[nm]], nm, c("lmw","learn75","lepop75"), 9, 3, "pop", "w")
    all_res9[[nm]] <- bind_rows(r_uw, r_w)
  }
  es9 <- bind_rows(all_res9) %>% mutate(dif_et = dif_to_et(dif, 3))
  write.csv(es9, file.path(OUT_F,"figureA9_data.csv"), row.names=FALSE)

  panels <- list(
    make_es_plot(es9[es9$frame=="mscz" & es9$var=="lmw",],    "A. Log Minimum Wage (MSCZ pairs sample)", -3, 5),
    make_es_plot(es9[es9$frame=="bcp"  & es9$var=="lmw",],    "B. Log Minimum Wage (BC pairs sample)",   -3, 5),
    make_es_plot(es9[es9$frame=="mscz" & es9$var=="learn75",],"C. Log Earnings (MSCZ pairs sample)",     -3, 5),
    make_es_plot(es9[es9$frame=="bcp"  & es9$var=="learn75",],"D. Log Earnings (BC pairs sample)",       -3, 5),
    make_es_plot(es9[es9$frame=="mscz" & es9$var=="lepop75",],"E. Log Employment Rate (MSCZ pairs sample)", -3, 5),
    make_es_plot(es9[es9$frame=="bcp"  & es9$var=="lepop75",],"F. Log Employment Rate (BC pairs sample)",   -3, 5)
  )
  pdf(file.path(OUT_F,"figureA9.pdf"), width=7, height=8)
  grid.arrange(grobs=panels, nrow=3); dev.off()
  cat("Written figureA9.pdf + figureA9_data.csv\n")
}

cat("\nDone with figureA2-A9.\n")
