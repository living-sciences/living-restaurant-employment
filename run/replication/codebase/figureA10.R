#!/usr/bin/env Rscript
# Port of figureA10.do — QCEW stacked DID robustness (with/without Michigan)
# Weighted only; outcomes: lepop75, lemp75
suppressPackageStartupMessages({
  library(haven); library(dplyr); library(fixest); library(ggplot2); library(gridExtra)
})

INT   <- "/workspace/output/replication/codebase/JNRRes/out/intermediate_results"
OUT_F <- "/workspace/output/replication/codebase/JNRRes/out/figures"
dir.create(OUT_F, recursive=TRUE, showWarnings=FALSE)

# --- load base frames ---
d_mscz <- read_dta(file.path(INT,"JNRR_qcew19_msczes.dta")) %>% filter(control_total==1)
d_bcp  <- read_dta(file.path(INT,"JNRR_qcew19_bcpes.dta"))  %>% filter(control_total==1)

# --- no-Michigan filter: drop pairs where Michigan (statefips==26) is the treated
#     state in year 2014 ---
filter_no_mi <- function(d) {
  d %>%
    mutate(event_state = event_combined * statefips) %>%
    group_by(pair_id_num, year) %>%
    mutate(event_state2 = sum(event_state, na.rm=TRUE)) %>%
    ungroup() %>%
    filter(!(event_state2 == 26 & year == 2014)) %>%
    select(-event_state, -event_state2)
}

frames <- list(
  mscznm = filter_no_mi(d_mscz),
  bcpnm  = filter_no_mi(d_bcp),
  msczes = d_mscz,
  bcpes  = d_bcp
)

# --- run 9 weighted regressions per frame × var ---
run_es_w <- function(d, frame_name, vars) {
  sel <- d$event_combined==1 | d$clean_control==1
  dsub <- d[sel,]
  wts <- as.numeric(dsub$pop)
  d2 <- dsub %>% mutate(pair_id_num=factor(pair_id_num), year=factor(year))

  out <- list()
  for (v in vars) {
    coefs <- lo95 <- hi95 <- rep(NA_real_, 9)
    coefs[3] <- 0; lo95[3] <- 0; hi95[3] <- 0  # omit dif3
    for (i in c(1:2, 4:9)) {
      yv <- paste0(v, "_dif", i)
      if (!yv %in% names(d2) || sum(!is.na(d2[[yv]])) < 5) next
      ok <- !is.na(d2[[yv]])
      fit <- tryCatch(
        feols(as.formula(paste0(yv," ~ event_combined | pair_id_num^year")),
              data=d2[ok,], weights=wts[ok], cluster=~statefips, warn=FALSE, notes=FALSE),
        error=function(e) NULL
      )
      if (is.null(fit)) next
      ct <- coeftable(fit)
      coefs[i] <- ct["event_combined","Estimate"]
      se_i     <- ct["event_combined","Std. Error"]
      lo95[i]  <- coefs[i] - 1.96*se_i
      hi95[i]  <- coefs[i] + 1.96*se_i
    }
    out[[v]] <- data.frame(frame=frame_name, var=v, dif=1:9,
                           dif_et=1:9-4, coef=coefs, lo95=lo95, hi95=hi95)
  }
  bind_rows(out)
}

vars_a10 <- c("lepop75","lemp75")
all_res <- lapply(names(frames), function(nm) run_es_w(frames[[nm]], nm, vars_a10))
names(all_res) <- names(frames)
es10 <- bind_rows(all_res)
write.csv(es10, file.path(OUT_F,"figureA10_data.csv"), row.names=FALSE)

# --- plot helper ---
make_plot <- function(df, ttl) {
  ggplot(df, aes(x=dif_et, y=coef)) +
    geom_hline(yintercept=0, linetype="dashed", linewidth=0.4) +
    geom_errorbar(aes(ymin=lo95, ymax=hi95), width=0.2, color="#4472C4", alpha=0.5) +
    geom_line(color="#4472C4") +
    geom_point(shape=21, fill="white", color="#4472C4", size=1.5) +
    scale_x_continuous(breaks=-3:5) +
    labs(title=ttl, x="Years around MW increase event", y=NULL) +
    theme_bw(base_size=8) +
    theme(plot.title=element_text(size=7, face="bold"))
}

panels <- list(
  make_plot(es10[es10$frame=="mscznm" & es10$var=="lepop75",], "A. Log Emp. Rate (MSCZ - No Michigan Event)"),
  make_plot(es10[es10$frame=="bcpnm"  & es10$var=="lepop75",], "B. Log Emp. Rate (BC - No Michigan Event)"),
  make_plot(es10[es10$frame=="mscznm" & es10$var=="lemp75",],  "C. Log Emp. (MSCZ - No Michigan Event)"),
  make_plot(es10[es10$frame=="bcpnm"  & es10$var=="lemp75",],  "D. Log Emp. (BC - No Michigan Event)"),
  make_plot(es10[es10$frame=="msczes" & es10$var=="lemp75",],  "E. Log Employment (MSCZ pairs sample)"),
  make_plot(es10[es10$frame=="bcpes"  & es10$var=="lemp75",],  "F. Log Employment (BC pairs sample)")
)
pdf(file.path(OUT_F,"figureA10.pdf"), width=7, height=8)
grid.arrange(grobs=panels, nrow=3)
dev.off()
cat("Written figureA10.pdf + figureA10_data.csv\n")
