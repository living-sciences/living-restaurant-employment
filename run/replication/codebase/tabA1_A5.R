#!/usr/bin/env Rscript
# Port of tabA1.do, tabA3.do, tabA4.do, tabA5.do
suppressPackageStartupMessages({
  library(haven); library(dplyr); library(fixest)
})

INT   <- "/workspace/output/replication/codebase/JNRRes/out/intermediate_results"
OUT_T <- "/workspace/output/replication/codebase/JNRRes/out/tables"
dir.create(OUT_T, recursive=TRUE, showWarnings=FALSE)

# ---- reusable regression + summary function ----
run_table <- function(prefix, label, suffix="", filter_fn=NULL) {
  names_6 <- c(paste0(prefix,"_msczes"),
               paste0(prefix,"_bcpes"),
               paste0(prefix,"_msczes_00"),
               paste0(prefix,"_bcpes_00"),
               paste0(prefix,"_msczfull"),
               paste0(prefix,"_bcpfull"))
  files_6 <- c(paste0("JNRR_",prefix,"_msczes",suffix,".dta"),
               paste0("JNRR_",prefix,"_bcpes",suffix,".dta"),
               paste0("JNRR_",prefix,"_msczes_00",suffix,".dta"),
               paste0("JNRR_",prefix,"_bcpes_00",suffix,".dta"),
               paste0("JNRR_",prefix,"_msczfull",suffix,".dta"),
               paste0("JNRR_",prefix,"_bcpfull",suffix,".dta"))

  frames <- setNames(lapply(files_6, function(f) {
    d <- read_dta(file.path(INT, f))
    d <- d %>% filter(control_total==1)
    if (!is.null(filter_fn)) d <- filter_fn(d)
    d
  }), names_6)

  out_rows <- list()
  for (nm in names_6) {
    d <- frames[[nm]]
    dsub <- d[d$event_combined==1 | d$clean_control==1, ]
    d2 <- dsub %>% mutate(pair_id_num=factor(pair_id_num), year=factor(year))

    for (wt_col in list(NULL, "pop")) {
      wt_label <- if (is.null(wt_col)) "uw" else "w"
      wts <- if (!is.null(wt_col)) as.numeric(d2[[wt_col]]) else NULL

      run <- function(fml) {
        if (!is.null(wts))
          feols(fml, data=d2, weights=wts, cluster=~statefips, warn=FALSE, notes=FALSE)
        else
          feols(fml, data=d2, cluster=~statefips, warn=FALSE, notes=FALSE)
      }

      fits <- list(
        earn = run(learn75_dif  ~ event_combined | pair_id_num^year),
        emp  = run(lepop75_dif  ~ event_combined | pair_id_num^year),
        mwe  = run(lepop75_dif  ~ 1 | pair_id_num^year | max_lmw_dif ~ event_combined),
        owe  = run(lepop75_dif  ~ 1 | pair_id_num^year | learn75_dif  ~ event_combined)
      )

      var_map <- c(earn="event_combined", emp="event_combined",
                   mwe="fit_max_lmw_dif", owe="fit_learn75_dif")

      for (oc in names(fits)) {
        fit <- fits[[oc]]
        ct  <- coeftable(fit)
        v   <- var_map[[oc]]
        v   <- intersect(c(v, gsub("^fit_","",v), paste0("fit_",gsub("^fit_","",v))),
                         rownames(ct))[1]
        out_rows[[length(out_rows)+1]] <- data.frame(
          frame=nm, outcome=oc, weighted=wt_label,
          coef = if (!is.na(v)) ct[v,"Estimate"]   else NA_real_,
          se   = if (!is.na(v)) ct[v,"Std. Error"] else NA_real_,
          pval = if (!is.na(v)) ct[v,"Pr(>|t|)"]   else NA_real_,
          N    = nobs(fit),
          stringsAsFactors=FALSE)
      }
    }

    # summary stats
    sel2 <- d$event_combined==1 | d$clean_control==1
    dsub2 <- d[sel2,]
    ev2 <- dsub2[dsub2$event_total==1 & dsub2$control_total==1, ]
    n_ev <- length(unique(paste0(ev2$statefips[ev2$event_combined==1],"_",ev2$year[ev2$event_combined==1])))
    n_tp <- nrow(d[d$control_total==1,] %>% distinct(pair_id_num, year))
    n_dp <- nrow(d[d$control_total==1,] %>% distinct(pair_id_num))
    cat(sprintf("  %-30s  N_ev=%d  N_tp=%d  N_dp=%d\n", nm, n_ev, n_tp, n_dp))
  }

  out_df <- bind_rows(out_rows)
  write.csv(out_df, file.path(OUT_T, paste0(label,".csv")), row.names=FALSE)

  # print
  cat(sprintf("\n=== %s ===\n", toupper(label)))
  sig <- function(p) ifelse(p<0.01,"***",ifelse(p<0.05,"**",ifelse(p<0.1,"*","")))
  for (oc in c("earn","emp","mwe","owe")) {
    for (wt in c("uw","w")) {
      rows_oc <- out_df[out_df$outcome==oc & out_df$weighted==wt,]
      vals <- paste(sprintf("%.4f%s", rows_oc$coef, sig(rows_oc$pval)), collapse=" | ")
      cat(sprintf("%-6s %-4s: %s\n", oc, wt, vals))
    }
  }
  cat("Written", label, "\n")
  out_df
}

# tabA1 — QCEW19
cat("=== tabA1: QCEW19 ===\n")
run_table("qcew19", "tabA1")

# tabA3 — CBP common-pairs
cat("=== tabA3: CBP common-pairs ===\n")
run_table("cbpss", "tabA3")

# tabA4 — QCEW common-pairs
cat("=== tabA4: QCEW common-pairs ===\n")
run_table("qcewss", "tabA4")

# tabA5 — QCEW excl. Michigan 2014
cat("=== tabA5: QCEW excl. Michigan 2014 ===\n")
filter_mi <- function(d) {
  d <- d %>%
    mutate(event_state = event_combined * statefips) %>%
    group_by(pair_id_num, year) %>%
    mutate(event_state2 = sum(event_state, na.rm=TRUE)) %>%
    ungroup() %>%
    filter(!(event_state2 == 26 & year == 2014)) %>%
    select(-event_state, -event_state2)
  d
}
run_table("qcew19", "tabA5", filter_fn=filter_mi)

cat("\nDone with tabA1-A5.\n")
