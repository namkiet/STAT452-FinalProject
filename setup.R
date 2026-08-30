# Install the R packages required by all project analyses.
required_packages <- c(
  "car",
  "countrycode",
  "dplyr",
  "gbm",
  "ggplot2",
  "glmnet",
  "knitr",
  "lme4",
  "lmtest",
  "logistf",
  "maps",
  "MASS",
  "pROC",
  "quantreg",
  "randomForest",
  "rmarkdown",
  "sandwich",
  "scales",
  "xtable",
  "xgboost"
)

installed_packages <- rownames(installed.packages())
missing_packages <- setdiff(required_packages, installed_packages)

if (length(missing_packages) == 0) {
  message("All required R packages are already installed.")
} else {
  message("Installing: ", paste(missing_packages, collapse = ", "))
  install.packages(missing_packages, repos = "https://cloud.r-project.org")
}
