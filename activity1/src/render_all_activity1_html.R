rmd_files <- c(
  "activity1_preprocessing.Rmd",
  "activity1_eda.Rmd",
  "activity1_anova.Rmd",
  "activity1_linear.Rmd",
  "linear_improvement.rmd",
  "activity1_logistic.Rmd",
  "activity1_logistic_improvements.Rmd"
)

src_dir <- "activity1/src"
out_dir <- "activity1/output"

if (!dir.exists(out_dir)) {
  dir.create(out_dir, recursive = TRUE)
}

results <- list()

for (f in rmd_files) {
  input_path <- file.path(src_dir, f)
  out_name <- paste0(tools::file_path_sans_ext(f), ".html")
  cat("\n=======================================================\n")
  cat("Rendering (Isolated Sub-process):", input_path, "->", out_name, "\n")
  cat("=======================================================\n")
  
  t0 <- Sys.time()
  cmd <- sprintf(
    "rmarkdown::render('%s', output_format = 'html_document', output_dir = '%s', output_file = '%s', quiet = FALSE)",
    input_path, out_dir, out_name
  )
  
  status <- system2("Rscript", c("-e", shQuote(cmd)))
  t1 <- Sys.time()
  elapsed <- round(as.numeric(difftime(t1, t0, units = "secs")), 2)
  
  if (status == 0) {
    cat("SUCCESS:", out_name, "generated in", elapsed, "seconds.\n")
    results[[f]] <- list(status = "SUCCESS", file = out_name, time = elapsed)
  } else {
    cat("ERROR in", f, "with exit code", status, "\n")
    results[[f]] <- list(status = "ERROR", message = paste("Exit code", status))
  }
}

cat("\n=======================================================\n")
cat("SUMMARY OF RENDERING RESULTS (ALL 7 FILES):\n")
cat("=======================================================\n")
for (f in names(results)) {
  res <- results[[f]]
  if (res$status == "SUCCESS") {
    cat(sprintf("[OK] %-38s -> %-38s (%s s)\n", f, res$file, res$time))
  } else {
    cat(sprintf("[FAILED] %-38s : %s\n", f, res$message))
  }
}
