suppressPackageStartupMessages({
  library(MASS)
  library(glmnet)
  library(lme4)
  library(quantreg)
  library(randomForest)
  library(gbm)
  library(car)
  library(dplyr)
  library(ggplot2)
  library(scales)
})

cat("Running export of linear improvement figures...\n")

df_raw <- read.csv("activity1/dataset/ds_salaries.csv")
df_raw <- subset(df_raw, select = -c(X, salary, salary_currency))
df <- distinct(df_raw) # Deduplicated N = 565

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

smear_invert <- function(pred_z, res_z) {
  mu1 <- mean(res_z); mu2 <- mean(res_z^2); mu3 <- mean(res_z^3)
  u <- 1 + pred_z / 3
  pmax(u^3 + u^2 * mu1 + (u / 3) * mu2 + (1 / 27) * mu3, 0)
}

rmse <- function(a, p) sqrt(mean((a - p)^2))
mae <- function(a, p) mean(abs(a - p))
r2 <- function(a, p) 1 - sum((a - p)^2) / sum((a - mean(a))^2)

# Figure 1: Repeated CV stability boxplot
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

    rf_fit <- randomForest(salary_in_usd ~ experience_level + job_category + company_size + employee_residence_group + work_year + remote_ratio,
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

pdf("report/figures/activity1/regression/linear_rep_cv_stability.pdf", width = 7, height = 3.8)
par(mar = c(4.5, 11, 2.5, 1))
boxplot(CV_RMSE ~ Model, data = df_rep_cv, horizontal = TRUE, las = 1,
        col = c("#4575b4", "#74add1", "#abd9e9", "#fdae61", "#f46d43"),
        main = "10x10 Repeated CV RMSE Distribution across Models",
        xlab = "Out-of-Fold CV RMSE (USD)")
dev.off()

# Figure 2: Hierarchical BLUPs
train_df$raw_residence <- factor(train_data$employee_residence)
test_df$raw_residence <- factor(test_data$employee_residence)
lmer_fit <- lmer(transformed_salary ~ experience_level + job_category + company_size + (1 | raw_residence),
                 data = train_df, REML = TRUE)
ranef_df <- as.data.frame(ranef(lmer_fit)$raw_residence)
ranef_df$Country <- rownames(ranef(lmer_fit)$raw_residence)
colnames(ranef_df)[1] <- "BLUP_Intercept_Shift"
ranef_df <- ranef_df %>% arrange(BLUP_Intercept_Shift)
top_bottom_countries <- rbind(head(ranef_df, 6), tail(ranef_df, 6))

pdf("report/figures/activity1/regression/linear_hierarchical_blups.pdf", width = 7, height = 4.2)
par(mar = c(4.5, 7, 2.5, 1))
barplot(top_bottom_countries$BLUP_Intercept_Shift, names.arg = top_bottom_countries$Country, horiz = TRUE,
        las = 1, col = ifelse(top_bottom_countries$BLUP_Intercept_Shift > 0, "navy", "firebrick"),
        main = "Hierarchical Partial Pooling: Country Random Intercepts (BLUPs)",
        xlab = "Cube-Root Intercept Adjustment vs. Baseline")
abline(v = 0, lty = 2, col = "black")
dev.off()

# Figure 3: Conformal Prediction
set.seed(452)
n_tr <- nrow(train_df)
cal_idx <- sample(seq_len(n_tr), size = floor(0.30 * n_tr), replace = FALSE)
fit_idx <- setdiff(seq_len(n_tr), cal_idx)
fit_sub <- train_df[fit_idx, ]
cal_sub <- train_df[cal_idx, ]
m_conf <- lm(f_parsimonious, data = fit_sub)
p_cal_z <- predict(m_conf, newdata = cal_sub)
p_cal_usd <- smear_invert(p_cal_z, residuals(m_conf))
alpha_90 <- 0.10
scores <- abs(cal_sub$salary_in_usd - p_cal_usd)
n_cal <- length(scores)
q_conf_90 <- quantile(scores, probs = ceiling((n_cal + 1) * (1 - alpha_90)) / n_cal)

m_full_conf <- lm(f_parsimonious, data = train_df)
p_test_z <- predict(m_full_conf, newdata = test_df)
p_test_usd <- smear_invert(p_test_z, residuals(m_full_conf))
test_lower_90 <- pmax(p_test_usd - q_conf_90, 0)
test_upper_90 <- p_test_usd + q_conf_90

pdf("report/figures/activity1/regression/linear_conformal_intervals.pdf", width = 7, height = 4.2)
par(mar = c(4.5, 4.5, 2.5, 1))
ord_test <- order(p_test_usd)
idx_plot <- seq(1, length(ord_test), by = 2)

plot(seq_along(idx_plot), p_test_usd[ord_test][idx_plot] / 1000, type = "n",
     ylim = c(0, max(test_upper_90) / 1000 + 30),
     xlab = "Test Instances (Ranked by Predicted Salary)",
     ylab = "Salary in USD (Thousands)",
     main = "Split Conformal 90% Prediction Intervals on Independent Test Set")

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
legend("topleft", legend = c("Predicted Point Estimate", "Actual (Covered by 90% PI)", "Actual (Outside 90% PI)", "90% Conformal Interval"),
       pch = c(18, 19, 19, NA), lty = c(NA, NA, NA, 1), col = c("navy", "forestgreen", "firebrick", "#74add1"),
       lwd = c(NA, NA, NA, 2), bty = "n", cex = 0.82)
dev.off()

cat("Figures generated successfully.\n")
