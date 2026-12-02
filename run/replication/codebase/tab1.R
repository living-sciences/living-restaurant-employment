#!/usr/bin/env Rscript
# Port of Stata tab1.do — CBP pooled event-study estimates (Table 1)
suppressPackageStartupMessages({
  library(haven); library(dplyr); library(fixest)
})

INT <- "/workspace/output/replication/codebase/JNRRes/out/intermediate_results"
OUT_T <- "/workspace/output/replication/codebase/JNRRes/out/tables"
dir.create(OUT_T, recursive=TRUE, showWarnings=FALSE)

# ---- load six CBP frames (filtered to control_total==1) ----
frames <- list(
  cbp_msczes    = read_dta(file.path(INT,"JNRR_cbp_msczes.dta")),
  cbp_msczes_00 = read_dta(file.path(INT,"JNRR_cbp_msczes_00.dta")),
  cbp_msczfull  = read_dta(file.path(INT,"JNRR_cbp_msczfull.dta")),
  cbp_bcpes     = read_dta(file.path(INT,"JNRR_cbp_bcpes.dta")),
  cbp_bcpes_00  = read_dta(file.path(INT,"JNRR_cbp_bcpes_00.dta")),
  cbp_bcpfull   = read_dta(file.path(INT,"JNRR_cbp_bcpfull.dta"))
)
frames <- lapply(frames, function(d) d %>% filter(control_total==1))

# Column order for table output (matches esttab order in Stata)
col_order <- c("cbp_msczes","cbp_bcpes","cbp_msczes_00","cbp_bcpes_00","cbp_msczfull","cbp_bcpfull")

# ---- regression helper ----
# fixest: pair_id_num^year = interaction FE (Stata pair_id_num##year)
# IV: feols(y ~ 1 | FE | endog ~ instrument)
run_regs <- function(d, wt_col=NULL) {
  sel <- d$event_combined==1 | d$clean_control==1
  dsub <- d[sel,]
  if (!is.null(wt_col)) {
    wts <- as.numeric(dsub[[wt_col]])
  } else {
    wts <- NULL
  }
  d2 <- dsub %>%
    mutate(pair_id_num = factor(pair_id_num),
           year = factor(year))

  run <- function(fml) {
    if (!is.null(wts))
      feols(fml, data=d2, weights=wts, cluster=~statefips, warn=FALSE, notes=FALSE)
    else
      feols(fml, data=d2, cluster=~statefips, warn=FALSE, notes=FALSE)
  }
  list(
    earn = run(learn75_dif  ~ event_combined | pair_id_num^year),
    emp  = run(lepop75_dif  ~ event_combined | pair_id_num^year),
    mwe  = run(lepop75_dif  ~ 1 | pair_id_num^year | max_lmw_dif ~ event_combined),
    owe  = run(lepop75_dif  ~ 1 | pair_id_num^year | learn75_dif  ~ event_combined)
  )
}

# ---- extract coef/se from feols fit ----
extract_cs <- function(fit, var) {
  ct <- coeftable(fit)
  if (!var %in% rownames(ct)) {
    # IV: endogenous variable appears with "fit_" prefix sometimes
    alt <- paste0("fit_",var)
    if (alt %in% rownames(ct)) var <- alt
  }
  if (!var %in% rownames(ct)) return(c(coef=NA_real_, se=NA_real_, pval=NA_real_, N=NA_integer_))
  c(coef=ct[var,"Estimate"], se=ct[var,"Std. Error"], pval=ct[var,"Pr(>|t|)"], N=nobs(fit))
}

# ---- summary stats helper ----
summary_stats <- function(d) {
  sel <- d$event_combined==1 | d$clean_control==1
  dsub <- d[sel,]
  # filter further: event_total==1 & control_total==1 for event count
  ev_sub <- dsub %>% filter(event_total==1, control_total==1)
  ev_distinct <- ev_sub %>% distinct(statefips, year, event_combined)
  n_events <- sum(ev_distinct$event_combined == 1, na.rm=TRUE)
  # total treated pairs: distinct pair_id_num×year where control_total==1
  n_tpairs <- d %>% filter(control_total==1) %>% distinct(pair_id_num, year) %>% nrow()
  # distinct treated pairs: distinct pair_id_num where control_total==1
  n_dpairs <- d %>% filter(control_total==1) %>% distinct(pair_id_num) %>% nrow()
  list(n_events=n_events, n_tpairs=n_tpairs, n_dpairs=n_dpairs)
}

# ---- run everything ----
results_uw <- list()
results_w  <- list()
stats_list <- list()

for (nm in col_order) {
  d <- frames[[nm]]
  cat("Running:", nm, "\n")
  r_uw <- run_regs(d)
  r_w  <- run_regs(d, wt_col="pop")
  results_uw[[nm]] <- r_uw
  results_w[[nm]]  <- r_w
  stats_list[[nm]] <- summary_stats(d)
  cat("  fits OK; names:", paste(names(r_uw), collapse=","), "\n")
}

# ---- build output data frame ----
outcomes <- c("earn","emp","mwe","owe")
out_rows <- list()
for (nm in col_order) {
  s <- stats_list[[nm]]
  for (wt in c("uw","w")) {
    rlist <- if (wt=="uw") results_uw[[nm]] else results_w[[nm]]
    for (oc in outcomes) {
      fit <- rlist[[oc]]
      var <- switch(oc,
        earn = "event_combined",
        emp  = "event_combined",
        mwe  = "fit_max_lmw_dif",
        owe  = "fit_learn75_dif"
      )
      ct <- coeftable(fit)
      var_actual <- intersect(c(var, gsub("^fit_","",var), paste0("fit_",gsub("^fit_","",var))), rownames(ct))[1]
      row <- data.frame(
        frame    = nm,
        outcome  = oc,
        weighted = wt,
        coef     = if (!is.na(var_actual)) ct[var_actual,"Estimate"] else NA_real_,
        se       = if (!is.na(var_actual)) ct[var_actual,"Std. Error"] else NA_real_,
        pval     = if (!is.na(var_actual)) ct[var_actual,"Pr(>|t|)"] else NA_real_,
        N        = nobs(fit),
        n_events = s$n_events,
        n_tpairs = s$n_tpairs,
        n_dpairs = s$n_dpairs,
        stringsAsFactors = FALSE
      )
      out_rows[[length(out_rows)+1]] <- row
    }
  }
}
out_df <- bind_rows(out_rows)
write.csv(out_df, file.path(OUT_T,"tab1.csv"), row.names=FALSE)
cat("Written tab1.csv\n")

# ---- print table in console (for log) ----
cat("\n=== TABLE 1: CBP Pooled Event-Study Estimates ===\n")
cat(sprintf("%-16s %-6s %-4s %10s %10s %10s %8s\n",
    "Frame","Outcome","Wt","Coef","SE","p-val","N"))
cat(strrep("-",70),"\n")
for (i in seq_len(nrow(out_df))) {
  r <- out_df[i,]
  cat(sprintf("%-16s %-6s %-4s %10.4f %10.4f %10.4f %8d\n",
      r$frame, r$outcome, r$weighted, r$coef, r$se, r$pval, r$N))
}

# ---- write LaTeX table ----
sig <- function(p) ifelse(p<0.01,"***",ifelse(p<0.05,"**",ifelse(p<0.1,"*","")))
fmt3 <- function(x) formatC(round(x,3), format="f", digits=3)

tex_lines <- c(
  "\\begin{table}",
  "\\caption{Event-study pooled estimates, CBP data}",
  "\\begin{tabular*}{\\hsize}{@{\\extracolsep{\\fill}}lcccccc@{}}",
  "\\hline\\hline",
  " & \\multicolumn{2}{c}{1990--2016} & \\multicolumn{2}{c}{2000--2016} & \\multicolumn{2}{c}{1990--2016 (FP)} \\\\",
  "\\cmidrule(lr){2-3}\\cmidrule(lr){4-5}\\cmidrule(lr){6-7}",
  " & MSCZ & BC & MSCZ & BC & MSCZ & BC \\\\",
  "\\midrule",
  "\\multicolumn{5}{l}{\\textbf{A. Unweighted}} \\\\ & & & \\\\"
)
col_seq <- c("cbp_msczes","cbp_bcpes","cbp_msczes_00","cbp_bcpes_00","cbp_msczfull","cbp_bcpfull")
for (oc in outcomes) {
  lab <- c(earn="Log earnings",emp="Log employment rate",mwe="MWE",owe="OWE")[oc]
  vals <- sapply(col_seq, function(nm) {
    r <- out_df[out_df$frame==nm & out_df$outcome==oc & out_df$weighted=="uw",]
    paste0(fmt3(r$coef), sig(r$pval))
  })
  se_vals <- sapply(col_seq, function(nm) {
    r <- out_df[out_df$frame==nm & out_df$outcome==oc & out_df$weighted=="uw",]
    paste0("(",fmt3(r$se),")")
  })
  tex_lines <- c(tex_lines,
    paste0(lab, " & ", paste(vals, collapse=" & "), " \\\\"),
    paste0(" & ", paste(se_vals, collapse=" & "), " \\\\"))
}
tex_lines <- c(tex_lines,
  "\\\\",
  "\\multicolumn{5}{l}{\\textbf{B. Weighted by population}} \\\\ & & & \\\\"
)
for (oc in outcomes) {
  lab <- c(earn="Log earnings",emp="Log employment rate",mwe="MWE",owe="OWE")[oc]
  vals <- sapply(col_seq, function(nm) {
    r <- out_df[out_df$frame==nm & out_df$outcome==oc & out_df$weighted=="w",]
    paste0(fmt3(r$coef), sig(r$pval))
  })
  se_vals <- sapply(col_seq, function(nm) {
    r <- out_df[out_df$frame==nm & out_df$outcome==oc & out_df$weighted=="w",]
    paste0("(",fmt3(r$se),")")
  })
  tex_lines <- c(tex_lines,
    paste0(lab, " & ", paste(vals, collapse=" & "), " \\\\"),
    paste0(" & ", paste(se_vals, collapse=" & "), " \\\\"))
}

# stats rows (from last weighted run = OWE weighted, same stats for all outcomes)
stats_row <- function(label, getter) {
  vals <- sapply(col_seq, function(nm) getter(stats_list[[nm]]))
  paste0(label, " & ", paste(vals, collapse=" & "), " \\\\")
}
# N from last fit
N_row <- sapply(col_seq, function(nm) {
  r <- out_df[out_df$frame==nm & out_df$outcome=="owe" & out_df$weighted=="uw",]
  formatC(r$N, format="d", big.mark=",")
})

tex_lines <- c(tex_lines,
  "\\hline",
  stats_row("Events evaluated", function(s) s$n_events),
  paste0("Observations & ", paste(N_row, collapse=" & "), " \\\\"),
  stats_row("Total treated pairs", function(s) s$n_tpairs),
  stats_row("Distinct treated pairs", function(s) s$n_dpairs),
  "\\hline\\hline",
  "\\end{tabular*}",
  "\\end{table}"
)
writeLines(tex_lines, file.path(OUT_T,"tab1.tex"))
cat("Written tab1.tex\n")
