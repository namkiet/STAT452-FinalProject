all_rmd_files <- c(
  # Activity 1
  "activity1/src/activity1_preprocessing.Rmd",
  "activity1/src/activity1_eda.Rmd",
  "activity1/src/activity1_anova.Rmd",
  "activity1/src/activity1_linear.Rmd",
  "activity1/src/linear_improvement.rmd",
  "activity1/src/activity1_logistic.Rmd",
  "activity1/src/activity1_logistic_improvements.Rmd",
  # Activity 2
  "activity2/src/activity2_preprocess.Rmd",
  "activity2/src/activity2_eda.Rmd",
  "activity2/src/activity2_anova.Rmd",
  "activity2/src/activity2_ancova.Rmd",
  "activity2/src/activity2_linear.Rmd"
)

cat("=========================================================================\n")
cat("STARTING FULL END-TO-END RMD COMPILATION VERIFICATION (12 FILES)\n")
cat("=========================================================================\n")

results <- list()

for (input_path in all_rmd_files) {
  stopifnot(file.exists(input_path))
  
  parts <- strsplit(input_path, "/")[[1]]
  activity_folder <- parts[1] # e.g. activity1 or activity2
  file_name <- parts[length(parts)]
  out_dir <- file.path(activity_folder, "output")
  out_name <- paste0(tools::file_path_sans_ext(file_name), ".html")
  
  if (!dir.exists(out_dir)) {
    dir.create(out_dir, recursive = TRUE)
  }
  
  cat(sprintf("\n[%d/%d] Compiling: %s ...\n", length(results) + 1, length(all_rmd_files), input_path))
  
  t0 <- Sys.time()
  cmd <- sprintf(
    "rmarkdown::render('%s', output_format = 'html_document', output_dir = '%s', output_file = '%s', quiet = TRUE)",
    input_path, out_dir, out_name
  )
  
  status <- system2("Rscript", c("-e", shQuote(cmd)), stdout = TRUE, stderr = TRUE)
  exit_code <- attr(status, "status")
  if (is.null(exit_code)) exit_code <- 0
  
  t1 <- Sys.time()
  elapsed <- round(as.numeric(difftime(t1, t0, units = "secs")), 2)
  
  dest_file <- file.path(out_dir, out_name)
  file_ok <- file.exists(dest_file) && (file.info(dest_file)$size > 0)
  
  if (exit_code == 0 && file_ok) {
    size_kb <- round(file.info(dest_file)$size / 1024, 1)
    cat(sprintf("  -> SUCCESS: %s (%s KB, %s s)\n", out_name, size_kb, elapsed))
    results[[input_path]] <- list(status = "PASS", time = elapsed, size_kb = size_kb, file = dest_file)
  } else {
    cat(sprintf("  -> FAILED: Exit code %d\n", exit_code))
    cat("  Log output:\n", paste(status, collapse = "\n"), "\n")
    results[[input_path]] <- list(status = "FAIL", exit_code = exit_code, log = status)
  }
}

cat("\n=========================================================================\n")
cat("FINAL AUDIT SUMMARY:\n")
cat("=========================================================================\n")
all_passed <- TRUE
for (input_path in names(results)) {
  res <- results[[input_path]]
  if (res$status == "PASS") {
    cat(sprintf(" [PASS] %-50s -> %7.1f KB (%5.2f s)\n", input_path, res$size_kb, res$time))
  } else {
    all_passed <- FALSE
    cat(sprintf(" [FAIL] %-50s (Exit code %s)\n", input_path, res$exit_code))
  }
}
cat("=========================================================================\n")
if (all_passed) {
  cat("VERIFICATION COMPLETE: ALL 12 RMD FILES COMPILED SUCCESSFULLY (100% PASS)!\n")
} else {
  cat("VERIFICATION FAILED: Some Rmd files failed to compile.\n")
}
cat("=========================================================================\n")
