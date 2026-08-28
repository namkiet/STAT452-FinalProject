suppressPackageStartupMessages({
  library(dplyr)
  library(MASS)
  library(car)
})

df <- read.csv("dataset/salaries_clean.csv")
set.seed(452)
n_train <- floor(0.80 * nrow(df))
train_idx <- sample(seq_len(nrow(df)), size = n_train, replace = FALSE)
train_data <- df[train_idx, ]
test_data <- df[-train_idx, ]

make_location_spec <- function(x, minimum_count = 15) {
  counts <- table(x)
  retained <- names(counts[counts >= minimum_count])
  reference <- names(which.max(counts))
  levels <- c(reference, sort(setdiff(retained, reference)), "Other")
  list(retained = retained, levels = levels, reference = reference)
}

employee_residence_spec <- make_location_spec(train_data$employee_residence)
company_location_spec <- make_location_spec(train_data$company_location)

prepare_full_model_data <- function(data, employee_spec, company_spec) {
  data$work_year <- factor(data$work_year, levels = c(2020, 2021, 2022))
  data$experience_level <- factor(data$experience_level, levels = c("EN", "MI", "SE", "EX"))
  data$employment_type <- factor(data$employment_type, levels = c("FT", "PT", "CT", "FL"))
  data$job_category <- factor(
    data$job_category,
    levels = c("Data Analyst", "Data Engineer", "Data Scientist", "ML/AI Engineer", "Management/Lead")
  )
  data$remote_ratio <- factor(data$remote_ratio, levels = c(0, 50, 100))
  data$company_size <- factor(data$company_size, levels = c("S", "M", "L"))

  employee_group <- ifelse(
    data$employee_residence %in% employee_spec$retained,
    data$employee_residence, "Other"
  )
  data$employee_residence_group <- factor(employee_group, levels = employee_spec$levels)
  
  data$same_country <- factor(
    ifelse(data$employee_residence == data$company_location, "Same", "Different"),
    levels = c("Same", "Different")
  )
  data
}

train_data <- prepare_full_model_data(train_data, employee_residence_spec, company_location_spec)
test_data <- prepare_full_model_data(test_data, employee_residence_spec, company_location_spec)

y_train_z <- (train_data$salary_in_usd^(1/3) - 1) / (1/3)
train_data$transformed_salary <- y_train_z

f_bic_factor <- transformed_salary ~ experience_level + job_category + company_size +
  employee_residence_group + same_country

parsimonious_lm <- lm(f_bic_factor, data = train_data)

# 1. Standardized Betas for Continuous Regression
x_mat <- model.matrix(f_bic_factor, data = train_data)[, -1]
s_x <- apply(x_mat, 2, sd)
s_y <- sd(train_data$transformed_salary)
coefs <- coef(parsimonious_lm)[-1]
std_beta <- coefs * (s_x / s_y)

feature_labels <- c(
  "experience_levelMI" = "Experience: Mid (MI)",
  "experience_levelSE" = "Experience: Senior (SE)",
  "experience_levelEX" = "Experience: Executive (EX)",
  "job_categoryData Engineer" = "Role: Data Engineer",
  "job_categoryData Scientist" = "Role: Data Scientist",
  "job_categoryML/AI Engineer" = "Role: ML/AI Engineer",
  "job_categoryManagement/Lead" = "Role: Management/Lead",
  "company_sizeM" = "Company Size: Medium",
  "company_sizeL" = "Company Size: Large",
  "employee_residence_groupCA" = "Residence: Canada",
  "employee_residence_groupDE" = "Residence: Germany",
  "employee_residence_groupGB" = "Residence: Great Britain",
  "employee_residence_groupIN" = "Residence: India",
  "employee_residence_groupOther" = "Residence: Other Countries",
  "same_countryDifferent" = "Cross-Border Employer"
)

std_df <- data.frame(
  Feature = feature_labels[names(std_beta)],
  Std_Beta = as.numeric(std_beta),
  Raw_Beta = as.numeric(coefs)
)
std_df <- std_df[order(std_df$Std_Beta), ]

# Plot 1: Continuous Regression Feature Importance
pdf("report/figures/activity1/continuous_feature_importance.pdf", width = 7, height = 4.8)
par(mar = c(4.5, 10.5, 2.5, 1))
bar_cols <- ifelse(std_df$Std_Beta > 0, "steelblue", "coral")
barplot(std_df$Std_Beta, horiz = TRUE, names.arg = std_df$Feature, las = 1,
        col = bar_cols, border = "white", cex.names = 0.75,
        xlab = "Standardized Regression Coefficient (Beta*)",
        main = "Standardized Feature Importance: Continuous Salary Regression")
grid(nx = NULL, ny = NA, col = "gray85")
abline(v = 0, col = "black", lwd = 1.2)
legend("bottomright", legend = c("Positive Premium", "Negative Penalty"),
       fill = c("steelblue", "coral"), border = "white", bty = "n", cex = 0.85)
dev.off()

# Save PNG for notebook
png("/Users/caoquanghung/.gemini/antigravity-ide/brain/5670d4e0-2173-4772-955e-83f9e5a2a2d9/scratch/plots_linear/plot_continuous_importance.png", width = 750, height = 500, res = 100)
par(mar = c(4.5, 10.5, 2.5, 1))
barplot(std_df$Std_Beta, horiz = TRUE, names.arg = std_df$Feature, las = 1,
        col = bar_cols, border = "white", cex.names = 0.75,
        xlab = "Standardized Regression Coefficient (Beta*)",
        main = "Standardized Feature Importance (Cube-Root Regression)")
grid(nx = NULL, ny = NA, col = "gray85")
abline(v = 0, col = "black", lwd = 1.2)
legend("bottomright", legend = c("Positive Premium", "Negative Penalty"),
       fill = c("steelblue", "coral"), border = "white", bty = "n", cex = 0.85)
dev.off()

# 2. Logistic Regression Odds Ratios & Forest Plot
q3_cutoff <- quantile(train_data$salary_in_usd, 0.75)
train_data$is_top_25 <- as.integer(train_data$salary_in_usd > q3_cutoff)
train_data$employment_type_grouped <- factor(
  ifelse(train_data$employment_type == "FT", "FT", "Non_FT"),
  levels = c("FT", "Non_FT")
)

logistic_model <- glm(
  is_top_25 ~ work_year + experience_level + employment_type_grouped +
    job_category + remote_ratio + company_size + employee_residence_group + same_country,
  data = train_data,
  family = binomial(link = "logit")
)

log_coefs <- summary(logistic_model)$coefficients[-1, ]
or <- exp(log_coefs[, "Estimate"])
ci_low <- exp(log_coefs[, "Estimate"] - 1.96 * log_coefs[, "Std. Error"])
ci_high <- exp(log_coefs[, "Estimate"] + 1.96 * log_coefs[, "Std. Error"])

forest_labels <- c(
  "experience_levelEX" = "Experience: Executive (EX)",
  "job_categoryML/AI Engineer" = "Role: ML/AI Engineer",
  "experience_levelSE" = "Experience: Senior (SE)",
  "job_categoryManagement/Lead" = "Role: Management/Lead",
  "experience_levelMI" = "Experience: Mid-Level (MI)",
  "job_categoryData Scientist" = "Role: Data Scientist",
  "job_categoryData Engineer" = "Role: Data Engineer",
  "same_countryDifferent" = "Cross-Border Employer",
  "company_sizeL" = "Company Size: Large",
  "company_sizeM" = "Company Size: Medium",
  "employment_type_groupedNon_FT" = "Employment: Non-Full-Time",
  "employee_residence_groupCA" = "Residence: Canada",
  "employee_residence_groupDE" = "Residence: Germany",
  "employee_residence_groupGB" = "Residence: Great Britain",
  "employee_residence_groupIN" = "Residence: India",
  "employee_residence_groupOther" = "Residence: Other Countries"
)

matched_names <- intersect(names(forest_labels), rownames(log_coefs))
or_sub <- or[matched_names]
ci_l <- ci_low[matched_names]
ci_h <- ci_high[matched_names]
names_sub <- forest_labels[matched_names]

ord <- order(or_sub)
labels_plot <- names_sub[ord]
or_plot <- or_sub[ord]
ci_l_plot <- ci_l[ord]
ci_h_plot <- ci_h[ord]

pdf("report/figures/activity1/logistic_feature_importance.pdf", width = 7.5, height = 5)
par(mar = c(4.5, 11.5, 2.5, 1))
y_pos <- seq_along(or_plot)
plot(or_plot, y_pos, log = "x", pch = 19, col = "navy", xlim = c(0.002, 1000),
     xlab = "Odds Ratio (log scale with 95% Wald CI)", ylab = "", yaxt = "n",
     main = "Top 25% Income Probability: Odds Ratios & Impact")
axis(2, at = y_pos, labels = labels_plot, las = 1, cex.axis = 0.75)
abline(v = 1, col = "firebrick", lty = 2, lwd = 1.5)
for (i in seq_along(or_plot)) {
  arrows(pmax(ci_l_plot[i], 0.002), y_pos[i], pmin(ci_h_plot[i], 1000), y_pos[i], angle = 90, code = 3, length = 0.03, col = "royalblue")
}
points(or_plot, y_pos, pch = 19, col = "navy", cex = 1.1)
legend("bottomright", legend = c("Point Estimate (OR)", "95% CI", "Null Effect (OR = 1)"),
       pch = c(19, NA, NA), lty = c(NA, 1, 2), lwd = c(NA, 1, 1.5),
       col = c("navy", "royalblue", "firebrick"), bty = "n", cex = 0.8)
dev.off()

png("/Users/caoquanghung/.gemini/antigravity-ide/brain/5670d4e0-2173-4772-955e-83f9e5a2a2d9/scratch/plots/plot_logistic_importance.png", width = 750, height = 500, res = 100)
par(mar = c(4.5, 11.5, 2.5, 1))
plot(or_plot, y_pos, log = "x", pch = 19, col = "navy", xlim = c(0.002, 1000),
     xlab = "Odds Ratio (log scale with 95% Wald CI)", ylab = "", yaxt = "n",
     main = "Top 25% Salary: Odds Ratios & Feature Impact")
axis(2, at = y_pos, labels = labels_plot, las = 1, cex.axis = 0.75)
abline(v = 1, col = "firebrick", lty = 2, lwd = 1.5)
for (i in seq_along(or_plot)) {
  arrows(pmax(ci_l_plot[i], 0.002), y_pos[i], pmin(ci_h_plot[i], 1000), y_pos[i], angle = 90, code = 3, length = 0.03, col = "royalblue")
}
points(or_plot, y_pos, pch = 19, col = "navy", cex = 1.1)
legend("bottomright", legend = c("Odds Ratio (OR)", "95% CI", "Baseline (OR = 1)"),
       pch = c(19, NA, NA), lty = c(NA, 1, 2), lwd = c(NA, 1, 1.5),
       col = c("navy", "royalblue", "firebrick"), bty = "n", cex = 0.8)
dev.off()

cat("All Feature Importance Figures generated successfully!\n")
