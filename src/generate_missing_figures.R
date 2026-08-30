suppressPackageStartupMessages({
  library(MASS)
  library(dplyr)
})

project_root <- "C:/Users/G15 5515/Desktop/hoctap/HCMUS/hk6_statistic2/STAT452-FinalProject"
setwd(project_root)

# make output directory if needed
out_dir <- "report/figures/activity1/regression"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

smear_invert <- function(pred_z, res_z) {
  mu1 <- mean(res_z)
  mu2 <- mean(res_z^2)
  mu3 <- mean(res_z^3)
  u <- 1 + pred_z / 3
  pmax(u^3 + u^2 * mu1 + (u / 3) * mu2 + (1 / 27) * mu3, 0)
}

rmse <- function(actual, predicted) {
  sqrt(mean((actual - predicted)^2, na.rm = TRUE))
}

df_raw <- read.csv("activity1/dataset/ds_salaries.csv")
df_raw <- subset(df_raw, select = -c(X, salary, salary_currency))
df <- distinct(df_raw)

df <- df %>%
  mutate(
    job_category = case_when(
      grepl("manager|director|head|lead", job_title, ignore.case = TRUE) ~ "Management/Lead",
      grepl("machine learning|ML Engineer|computer vision|NLP", job_title, ignore.case = TRUE) ~ "ML/AI Engineer",
      grepl("data engineer|data architect|ETL|data science engineer", job_title, ignore.case = TRUE) ~ "Data Engineer",
      grepl("analyst|analytics|data specialist", job_title, ignore.case = TRUE) ~ "Data Analyst",
      grepl("scientist|research|data science consultant", job_title, ignore.case = TRUE) ~ "Data Scientist",
      TRUE ~ "Other"
    )
  )

set.seed(452)
n_total <- nrow(df)
n_train <- floor(0.80 * n_total)
train_idx <- sample(seq_len(n_total), size = n_train, replace = FALSE)
test_idx <- setdiff(seq_len(n_total), train_idx)
train_data <- df[train_idx, ]
test_data <- df[test_idx, ]

make_location_spec <- function(x, minimum_count = 15) {
  counts <- table(x)
  retained <- names(counts[counts >= minimum_count])
  reference <- names(which.max(counts))
  levels <- c(reference, sort(setdiff(retained, reference)), "Other")
  list(retained = retained, levels = levels, reference = reference)
}

emp_spec <- make_location_spec(train_data$employee_residence, minimum_count = 15)

prep_data <- function(d, spec) {
  d$work_year <- factor(d$work_year, levels = c(2020, 2021, 2022))
  d$experience_level <- factor(d$experience_level, levels = c("EN", "MI", "SE", "EX"))
  d$employment_type <- factor(d$employment_type, levels = c("FT", "PT", "CT", "FL"))
  d$job_category <- factor(d$job_category, levels = c("Data Analyst", "Data Engineer", "Data Scientist", "ML/AI Engineer", "Management/Lead"))
  d$remote_ratio <- factor(d$remote_ratio, levels = c(0, 50, 100))
  d$company_size <- factor(d$company_size, levels = c("S", "M", "L"))
  res_grp <- ifelse(d$employee_residence %in% spec$retained, d$employee_residence, "Other")
  d$employee_residence_group <- factor(res_grp, levels = spec$levels)
  d$transformed_salary <- (d$salary_in_usd^(1/3) - 1) / (1/3)
  d
}

train_df <- prep_data(train_data, emp_spec)
test_df <- prep_data(test_data, emp_spec)

train_df$same_country <- factor(
  ifelse(train_df$employee_residence == train_df$company_location, "Same", "Different"),
  levels = c("Same", "Different")
)
test_df$same_country <- factor(
  ifelse(test_df$employee_residence == test_df$company_location, "Same", "Different"),
  levels = c("Same", "Different")
)

# 1) Box-Cox profile
base_formula <- salary_in_usd ~ work_year + experience_level + employment_type +
  job_category + remote_ratio + company_size + employee_residence_group + same_country
base_model <- lm(base_formula, data = train_df)
boxcox_profile <- MASS::boxcox(base_model, lambda = seq(-0.5, 1, by = 0.02), plotit = FALSE)
best_lambda <- boxcox_profile$x[which.max(boxcox_profile$y)]

pdf(file.path(out_dir, "boxcox_profile.pdf"), width = 7, height = 4.8)
par(mar = c(4.5, 4.5, 2.5, 1))
MASS::boxcox(base_model, lambda = seq(-0.5, 1, by = 0.02), plotit = TRUE)
abline(v = 1/3, col = "royalblue", lty = 2, lwd = 2)
legend("bottomright", legend = c(sprintf("Optimal lambda = %.2f", best_lambda), "Canonical Cube-Root (lambda = 1/3)"),
       col = c("black", "royalblue"), lty = c(1, 2), lwd = c(1, 2), bty = "n")
dev.off()

# 2) Q-Q comparison plot
cube_root_train_data <- data.frame(
  transformed_salary = (train_df$salary_in_usd^(1/3) - 1) / (1/3),
  train_df,
  check.names = FALSE
)

cube_root_model <- lm(
  transformed_salary ~ work_year + experience_level + employment_type +
    job_category + remote_ratio + company_size + employee_residence_group + same_country,
  data = cube_root_train_data
)
raw_std <- rstandard(base_model)
cube_std <- rstandard(cube_root_model)

pdf(file.path(out_dir, "qq_comparison.pdf"), width = 7, height = 4)
par(mfrow = c(1, 2), mar = c(4.5, 4.5, 2.5, 1))
qqnorm(raw_std, pch = 19, col = rgb(0.7, 0.2, 0.2, 0.5), main = "Raw Salary OLS: Q-Q Plot")
qqline(raw_std, col = "black", lwd = 2)
qqnorm(cube_std, pch = 19, col = rgb(0.2, 0.4, 0.7, 0.5), main = "Cube-Root OLS: Q-Q Plot")
qqline(cube_std, col = "firebrick", lwd = 2)
par(mfrow = c(1, 1))
dev.off()

# 3) Experience x company size interaction profile
final_interaction_model <- lm(
  transformed_salary ~ experience_level * company_size + job_category + employee_residence_group + same_country,
  data = train_df
)

interaction_prediction_grid <- expand.grid(
  experience_level = levels(train_df$experience_level),
  company_size = levels(train_df$company_size),
  job_category = factor("Data Analyst", levels = levels(train_df$job_category)),
  employee_residence_group = factor("US", levels = levels(train_df$employee_residence_group)),
  same_country = factor("Same", levels = levels(train_df$same_country)),
  stringsAsFactors = FALSE
)
interaction_prediction_grid$experience_level <- factor(interaction_prediction_grid$experience_level, levels = levels(train_df$experience_level))
interaction_prediction_grid$company_size <- factor(interaction_prediction_grid$company_size, levels = levels(train_df$company_size))
interaction_prediction_grid$job_category <- factor(interaction_prediction_grid$job_category, levels = levels(train_df$job_category))
interaction_prediction_grid$employee_residence_group <- factor(interaction_prediction_grid$employee_residence_group, levels = levels(train_df$employee_residence_group))
interaction_prediction_grid$same_country <- factor(interaction_prediction_grid$same_country, levels = levels(train_df$same_country))

interaction_grid_pred_z <- predict(final_interaction_model, newdata = interaction_prediction_grid)
interaction_grid_pred_usd <- smear_invert(interaction_grid_pred_z, residuals(final_interaction_model))

set.seed(2452)
n_draws <- 5000L
interaction_design <- model.matrix(delete.response(terms(final_interaction_model)), data = interaction_prediction_grid)
beta_draws <- MASS::mvrnorm(n = n_draws, mu = coef(final_interaction_model), Sigma = vcov(final_interaction_model))
pred_z_draws <- interaction_design %*% t(beta_draws)
pred_usd_draws <- smear_invert(pred_z_draws, residuals(final_interaction_model))
prediction_ci <- t(apply(pred_usd_draws, 1, quantile, probs = c(0.025, 0.975)))

interaction_prediction_table <- data.frame(
  Experience = interaction_prediction_grid$experience_level,
  Company_Size = interaction_prediction_grid$company_size,
  Predicted_Salary_USD = round(interaction_grid_pred_usd),
  CI_95_Lower = round(prediction_ci[, 1]),
  CI_95_Upper = round(prediction_ci[, 2])
)

experience_levels <- levels(train_df$experience_level)
company_sizes <- levels(train_df$company_size)
company_labels <- c(S = "Small", M = "Medium", L = "Large")
plot_colors <- c(S = "#D55E00", M = "#0072B2", L = "#009E73")
plot_offsets <- c(S = -0.08, M = 0, L = 0.08)

pdf(file.path(out_dir, "interaction_experience_size.pdf"), width = 6.5, height = 4.5)
plot(
  NA,
  xlim = c(0.7, length(experience_levels) + 0.3),
  ylim = range(c(interaction_prediction_table$CI_95_Lower, interaction_prediction_table$CI_95_Upper)) / 1000,
  xaxt = "n",
  xlab = "Experience Level",
  ylab = "Predicted Annual Salary (USD, thousands)",
  main = "Experience x Company Size: Predicted Salary"
)
axis(1, at = seq_along(experience_levels), labels = experience_levels)
grid(col = "grey90")
for (size in company_sizes) {
  rows <- which(interaction_prediction_table$Company_Size == size)
  rows <- rows[order(match(interaction_prediction_table$Experience[rows], experience_levels))]
  x_pos <- seq_along(experience_levels) + plot_offsets[[size]]
  y_pos <- interaction_prediction_table$Predicted_Salary_USD[rows] / 1000
  lower <- interaction_prediction_table$CI_95_Lower[rows] / 1000
  upper <- interaction_prediction_table$CI_95_Upper[rows] / 1000
  lines(x_pos, y_pos, type = "b", pch = 19, lwd = 2, col = plot_colors[[size]])
  arrows(x_pos, lower, x_pos, upper, angle = 90, code = 3, length = 0.04, col = plot_colors[[size]])
}
legend("topleft", legend = unname(company_labels[company_sizes]), col = plot_colors[company_sizes], lwd = 2, pch = 19, bty = "n")
dev.off()

# 4) Repeated CV stability boxplot
n_repeats <- 10
k_folds <- 10
rep_results <- list()
f_parsimonious <- transformed_salary ~ experience_level + job_category + company_size + employee_residence_group
f_interaction <- transformed_salary ~ experience_level + job_category + company_size + employee_residence_group + experience_level:company_size
x_mat_train_all <- model.matrix(~ work_year + experience_level + employment_type + job_category + remote_ratio + company_size + employee_residence_group, data = train_df)[, -1]

for (r in seq_len(n_repeats)) {
  set.seed(1000 + r * 37)
  folds <- sample(rep(seq_len(k_folds), length.out = nrow(train_df)))
  p_pars <- numeric(nrow(train_df))
  p_int <- numeric(nrow(train_df))
  p_lasso <- numeric(nrow(train_df))
  p_enet <- numeric(nrow(train_df))
  p_rf <- numeric(nrow(train_df))

  for (f in seq_len(k_folds)) {
    val_idx <- which(folds == f)
    tr_idx <- which(folds != f)
    tr_s <- train_df[tr_idx, ]
    val_s <- train_df[val_idx, ]

    m_p <- lm(f_parsimonious, data = tr_s)
    p_pars[val_idx] <- smear_invert(predict(m_p, newdata = val_s), residuals(m_p))

    m_i <- lm(f_interaction, data = tr_s)
    p_int[val_idx] <- smear_invert(predict(m_i, newdata = val_s), residuals(m_i))

    x_tr <- x_mat_train_all[tr_idx, ]
    x_val <- x_mat_train_all[val_idx, , drop = FALSE]
    cv_l <- glmnet::cv.glmnet(x_tr, tr_s$transformed_salary, alpha = 1, nfolds = 5)
    p_lz <- as.numeric(predict(cv_l, newx = x_val, s = "lambda.min"))
    p_lasso[val_idx] <- smear_invert(p_lz, tr_s$transformed_salary - as.numeric(predict(cv_l, newx = x_tr, s = "lambda.min")))

    cv_en <- glmnet::cv.glmnet(x_tr, tr_s$transformed_salary, alpha = 0.5, nfolds = 5)
    p_enz <- as.numeric(predict(cv_en, newx = x_val, s = "lambda.min"))
    p_enet[val_idx] <- smear_invert(p_enz, tr_s$transformed_salary - as.numeric(predict(cv_en, newx = x_tr, s = "lambda.min")))

    rf_fit <- randomForest::randomForest(salary_in_usd ~ experience_level + job_category + company_size + employee_residence_group + work_year + remote_ratio,
                                         data = tr_s, ntree = 100, mtry = 3)
    p_rf[val_idx] <- predict(rf_fit, newdata = val_s)
  }

  y_true <- train_df$salary_in_usd
  rep_results[[r]] <- data.frame(
    Repeat = r,
    Model = c("Parsimonious OLS", "Interaction OLS", "LASSO", "Elastic Net (a=0.5)", "Random Forest"),
    CV_RMSE = c(rmse(y_true, p_pars), rmse(y_true, p_int), rmse(y_true, p_lasso), rmse(y_true, p_enet), rmse(y_true, p_rf))
  )
}
df_rep_cv <- do.call(rbind, rep_results)

pdf(file.path(out_dir, "cv_stability.pdf"), width = 7, height = 3.8)
par(mar = c(4.5, 11, 2.5, 1))
boxplot(CV_RMSE ~ Model, data = df_rep_cv, horizontal = TRUE, las = 1,
        col = c("#4575b4", "#74add1", "#abd9e9", "#fdae61", "#f46d43"),
        main = "10x10 Repeated CV RMSE Distribution across Models",
        xlab = "Out-of-Fold CV RMSE (USD)")
dev.off()

# 5) OLS vs Random Forest scatter plot
m_pars_final <- lm(f_parsimonious, data = train_df)
pred_ols_test_z <- predict(m_pars_final, newdata = test_df)
pred_ols_test_usd <- smear_invert(pred_ols_test_z, residuals(m_pars_final))
rf_fit <- randomForest::randomForest(salary_in_usd ~ experience_level + job_category + company_size + employee_residence_group + work_year + remote_ratio,
                                     data = train_df, ntree = 500, mtry = 3, importance = TRUE)
pred_rf_test_usd <- predict(rf_fit, newdata = test_df)

pdf(file.path(out_dir, "ols_vs_rf_scatter.pdf"), width = 6.5, height = 5)
plot(test_df$salary_in_usd / 1000, pred_ols_test_usd / 1000,
     pch = 19, cex = 0.8, col = "#1f77b4",
     xlab = "Actual Salary (USD, thousands)",
     ylab = "Predicted Salary (USD, thousands)",
     main = "OLS vs Random Forest Test-Set Predictions",
     xlim = c(0, max(test_df$salary_in_usd, pred_ols_test_usd, pred_rf_test_usd) / 1000),
     ylim = c(0, max(test_df$salary_in_usd, pred_ols_test_usd, pred_rf_test_usd) / 1000))
points(test_df$salary_in_usd / 1000, pred_rf_test_usd / 1000, pch = 17, cex = 0.8, col = "#d62728")
abline(0, 1, col = "black", lwd = 1.5, lty = 2)
legend("topleft", legend = c("OLS", "Random Forest"), col = c("#1f77b4", "#d62728"), pch = c(19, 17), bty = "n")
dev.off()

# 6) Conformal intervals plot
set.seed(452)
train_n <- nrow(train_df)
cal_idx <- sample(seq_len(train_n), size = floor(0.30 * train_n), replace = FALSE)
fit_idx <- setdiff(seq_len(train_n), cal_idx)
fit_sub <- train_df[fit_idx, ]
cal_sub <- train_df[cal_idx, ]
m_conf <- lm(f_parsimonious, data = fit_sub)
p_cal_z <- predict(m_conf, newdata = cal_sub)
p_cal_usd <- smear_invert(p_cal_z, residuals(m_conf))
scores <- abs(cal_sub$salary_in_usd - p_cal_usd)
q_conf_90 <- quantile(scores, probs = ceiling((length(scores) + 1) * 0.9) / length(scores))
m_full_conf <- lm(f_parsimonious, data = train_df)
p_test_z <- predict(m_full_conf, newdata = test_df)
p_test_usd <- smear_invert(p_test_z, residuals(m_full_conf))
test_lower_90 <- pmax(p_test_usd - q_conf_90, 0)
test_upper_90 <- p_test_usd + q_conf_90

pdf(file.path(out_dir, "conformal_intervals.pdf"), width = 7, height = 4.5)
par(mar = c(4.5, 4.5, 2.5, 1))
ord_test <- order(p_test_usd)
idx_plot <- seq(1, length(ord_test), by = 2)
plot(seq_along(idx_plot), p_test_usd[ord_test][idx_plot] / 1000, type = "n",
     ylim = c(0, max(test_upper_90) / 1000 + 20),
     xlab = "Test Instances (Ranked by Predicted Salary)",
     ylab = "Salary in USD (Thousands)",
     main = "Split Conformal 90% Prediction Intervals")
for (i in seq_along(idx_plot)) {
  k <- idx_plot[i]
  arrows(i, test_lower_90[ord_test][k] / 1000, i, test_upper_90[ord_test][k] / 1000,
         length = 0.03, angle = 90, code = 3, col = "#74add1", lwd = 1.8)
}
points(seq_along(idx_plot), p_test_usd[ord_test][idx_plot] / 1000, pch = 18, col = "navy", cex = 1.2)
points(seq_along(idx_plot), test_df$salary_in_usd[ord_test][idx_plot] / 1000, pch = 19,
       col = ifelse(test_df$salary_in_usd[ord_test][idx_plot] >= test_lower_90[ord_test][idx_plot] &
                    test_df$salary_in_usd[ord_test][idx_plot] <= test_upper_90[ord_test][idx_plot],
                    "forestgreen", "firebrick"), cex = 1.1)
legend("topleft", legend = c("Predicted Point Estimate", "Actual (Covered)", "Actual (Outside)", "90% Conformal Interval"),
       pch = c(18, 19, 19, NA), lty = c(NA, NA, NA, 1), col = c("navy", "forestgreen", "firebrick", "#74add1"),
       lwd = c(NA, NA, NA, 2), bty = "n", cex = 0.8)
dev.off()

cat("Generated files:\n")
cat(file.path(out_dir, "boxcox_profile.pdf"), "\n")
cat(file.path(out_dir, "qq_comparison.pdf"), "\n")
cat(file.path(out_dir, "interaction_experience_size.pdf"), "\n")
cat(file.path(out_dir, "cv_stability.pdf"), "\n")
cat(file.path(out_dir, "ols_vs_rf_scatter.pdf"), "\n")
cat(file.path(out_dir, "conformal_intervals.pdf"), "\n")
