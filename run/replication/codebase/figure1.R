#!/usr/bin/env Rscript
# Port of Stata figure1.do — CBP event-study plots (Figure 1)
suppressPackageStartupMessages({
  library(haven); library(dplyr); library(fixest)
})

INT  <- "/workspace/output/replication/codebase/JNRRes/out/intermediate_results"
OUT_F <- "/workspace/output/replication/codebase/JNRRes/out/figures"
dir.create(OUT_F, recursive=TRUE, showWarnings=FALSE)

# ---- load CBP frames ----
frames <- list(
  cbp_msczes = read_dta(file.path(INT,"JNRR_cbp_msczes.dta")),
  cbp_bcpes  = read_dta(file.path(INT,"JNRR_cbp_bcpes.dta"))
)
frames <- lapply(frames, function(d) d %>% filter(control_total==1))

# ---- run 9 regressions (dif1..dif9) for each frame × variable ----
es_vars <- c("lmw","lepop75","learn75")
eventtime <- -3:5   # dif1=h-3, ..., dif4=h0, ..., dif9=h+5

all_results <- list()
for (nm in names(frames)) {
  d <- frames[[nm]]
  dsub <- d[d$event_combined==1 | d$clean_control==1, ]
  d2 <- dsub %>% mutate(pair_id_num=factor(pair_id_num), year=factor(year))
  for (v in es_vars) {
    coefs <- numeric(9); lo95 <- numeric(9); hi95 <- numeric(9)
    for (i in 1:9) {
      yv <- paste0(v,"_dif",i)
      if (!yv %in% names(d2) || all(is.na(d2[[yv]]))) {
        coefs[i] <- NA; lo95[i] <- NA; hi95[i] <- NA
        next
      }
      fml <- as.formula(paste0(yv, " ~ event_combined | pair_id_num^year"))
      fit <- tryCatch(
        feols(fml, data=d2[!is.na(d2[[yv]]),], cluster=~statefips, warn=FALSE, notes=FALSE),
        error = function(e) NULL
      )
      if (is.null(fit)) { coefs[i] <- NA; lo95[i] <- NA; hi95[i] <- NA; next }
      ct <- coeftable(fit)
      coefs[i] <- ct["event_combined","Estimate"]
      se_i     <- ct["event_combined","Std. Error"]
      lo95[i]  <- coefs[i] - 1.96*se_i
      hi95[i]  <- coefs[i] + 1.96*se_i
    }
    # dif3 = omitted category: set to 0
    coefs[3] <- 0; lo95[3] <- 0; hi95[3] <- 0
    all_results[[paste(nm, v, sep="_")]] <- data.frame(
      frame=nm, var=v, dif=1:9, eventtime=eventtime,
      coef=coefs, lo95=lo95, hi95=hi95
    )
  }
}
es_df <- bind_rows(all_results)

# ---- write CSV ----
write.csv(es_df, file.path(OUT_F,"figure1_data.csv"), row.names=FALSE)
cat("Written figure1_data.csv\n")

# ---- print key estimates ----
cat("\n=== FIGURE 1: CBP Event-Study Coefficients ===\n")
cat(sprintf("%-20s %-10s %4s %10s %10s %10s\n","Frame","Var","dif","Coef","lo95","hi95"))
cat(strrep("-",60),"\n")
for (i in seq_len(nrow(es_df))) {
  r <- es_df[i,]
  if (!is.na(r$coef))
    cat(sprintf("%-20s %-10s %4d %10.4f %10.4f %10.4f\n",
        r$frame, r$var, r$dif, r$coef, r$lo95, r$hi95))
}

# ---- produce PDF plot ----
suppressPackageStartupMessages(library(ggplot2))
p_list <- list()
panel_labels <- c(
  cbp_msczes_lmw    = "A. Log Minimum Wage (MSCZ pairs sample)",
  cbp_bcpes_lmw     = "B. Log Minimum Wage (BC pairs sample)",
  cbp_msczes_learn75= "C. Log Earnings (MSCZ pairs sample)",
  cbp_bcpes_learn75 = "D. Log Earnings (BC pairs sample)",
  cbp_msczes_lepop75= "E. Log Employment Rate (MSCZ pairs sample)",
  cbp_bcpes_lepop75 = "F. Log Employment Rate (BC pairs sample)"
)
plot_order <- c("cbp_msczes_lmw","cbp_bcpes_lmw",
                "cbp_msczes_learn75","cbp_bcpes_learn75",
                "cbp_msczes_lepop75","cbp_bcpes_lepop75")
for (key in plot_order) {
  parts <- strsplit(key,"_(?=[^_]+$)", perl=TRUE)[[1]]
  nm  <- sub("_[^_]+$","",key)   # e.g. cbp_msczes
  v   <- sub(".*_","",key)       # e.g. lmw
  sub_df <- es_df[es_df$frame==nm & es_df$var==v, ]
  p <- ggplot(sub_df, aes(x=eventtime, y=coef)) +
    geom_hline(yintercept=0, linetype="dashed", linewidth=0.4) +
    geom_vline(xintercept=-0.5, linetype="dotted", linewidth=0.3) +
    geom_errorbar(aes(ymin=lo95, ymax=hi95), width=0.2, color="steelblue") +
    geom_line(color="steelblue") +
    geom_point(shape=21, fill="white", color="steelblue", size=2) +
    scale_x_continuous(breaks=-3:5) +
    labs(title=panel_labels[[key]],
         x="Years around MW increase event",
         y="Coefficient") +
    theme_bw(base_size=9) +
    theme(plot.title=element_text(size=8, face="bold"))
  p_list[[key]] <- p
}

# combine 3x2 grid
library(gridExtra)
pdf(file.path(OUT_F,"figure1.pdf"), width=7, height=8)
grid.arrange(grobs=p_list[plot_order], nrow=3)
dev.off()
cat("Written figure1.pdf\n")
