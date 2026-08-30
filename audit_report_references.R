files_to_check <- c(
  "activity1_preprocessing",
  "activity1_eda",
  "activity1_anova",
  "activity1_linear",
  "linear_improvement",
  "activity1_logistic",
  "activity1_logistic_improvements",
  "activity2_preprocess",
  "activity2_eda",
  "activity2_anova",
  "activity2_ancova",
  "activity2_linear"
)

tex_files <- list.files("report", pattern = "\\.tex$", recursive = TRUE, full.names = TRUE)

cat("=========================================================================\n")
cat("AUDIT OF 12 REPRODUCIBLE ANALYSIS FILE REFERENCES IN LATEX REPORT:\n")
cat("=========================================================================\n")

audit_summary <- list()

for (f in files_to_check) {
  matches <- c()
  for (t in tex_files) {
    lines <- readLines(t, warn = FALSE)
    matched_lines <- which(grepl(f, lines, fixed = TRUE))
    if (length(matched_lines) > 0) {
      for (ln in matched_lines) {
        rel_tex <- sub("^report/", "", t)
        matches <- c(matches, sprintf("%s (line %d)", rel_tex, ln))
      }
    }
  }
  audit_summary[[f]] <- matches
}

for (f in names(audit_summary)) {
  m <- audit_summary[[f]]
  if (length(m) > 0) {
    cat(sprintf("[REFERENCED: %d place(s)] %-35s\n", length(m), f))
    for (item in m) {
      cat(sprintf("     -> %s\n", item))
    }
  } else {
    cat(sprintf("[MISSING REFERENCE] %-35s\n", f))
  }
}
cat("=========================================================================\n")
