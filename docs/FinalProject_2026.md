# Final Project Requirements

**Course:** Applied Statistics for Engineers and Scientists II  
**Document date:** August 5, 2026  
**Submission deadline:** **August 30, 2026**  
**Total:** 10 points

> Source: `FinalProject_2026.pdf`. The requirements below preserve the source content while normalizing its formatting for Markdown.

## 1. General requirements

- Each group is responsible for one topic consisting of two activities.
- Groups must work independently on their assigned topics. Copying from other groups is not allowed, and the grade is shared equally among group members.
- AI tools such as ChatGPT, Gemini, and Copilot may only be used as supportive study aids.
  - All submitted code, visualizations, interpretations, and report text must reflect the group's own understanding and be written in the group's own words.
  - Directly copying AI-generated code, tables, interpretations, or report text is prohibited and will result in a zero grade.
- Submit one report of at most **60 pages**, excluding appendices.
- The cover page must clearly state:
  - Full names of all group members;
  - Student IDs.
- Use **R/RStudio** for the project analysis.
- The report must include:
  - Table of contents;
  - Title;
  - Cover image (optional);
  - Data collection and cleaning, where applicable;
  - Data description;
  - Statistical analysis;
  - R code;
  - References;
  - Data sources;
  - Breakdown of each group member's contributions.
- The report must be presented logically, clearly, and scientifically.
- The report must clearly discuss:
  - Research objectives and the significance of the selected topic;
  - Data characteristics;
  - Statistical methods;
  - Analysis and results;
  - Conclusions;
  - Recommendations;
  - Further discussion, where relevant.

## 2. Submission package

Upload **one compressed file** to Moodle by **August 30, 2026**. It must contain:

1. One PDF report;
2. One folder containing R code files (`.R`, `.html`, or `.Rmd`);
3. One folder containing the data used in the analysis.

## 3. Activity 1 — Data Science job salaries (6 points)

### 3.1 Objective and dataset

Use `ds-salaries.csv` to perform exploratory data analysis, statistical hypothesis testing, and predictive modeling to evaluate factors influencing Data Science job salaries globally.

The dataset is sourced from Kaggle's **Data Science Job Salaries** dataset and contains **607 observations and 11 variables**:

| Variable | Description |
|---|---|
| `work-year` | Year in which the salary was paid. |
| `experience-level` | Experience level: EN = Entry-level/Junior; MI = Mid-level/Intermediate; SE = Senior-level/Expert; EX = Executive-level/Director. |
| `employment-type` | Employment type: PT = Part-time; FT = Full-time; CT = Contract; FL = Freelance. |
| `job-title` | Role held during the year. |
| `salary` | Total gross salary paid. |
| `salary-currency` | Salary currency as an ISO 4217 code. |
| `salary-in-usd` | Salary converted to USD using the respective year's average USD exchange rate from `fxdata.foorilla.com`. |
| `employee-residence` | Employee's primary country of residence during the work year, as an ISO 3166 country code. |
| `remote-ratio` | Overall amount of remote work. The source PDF only shows “0 No remote work (less than 20...” and does not display the remainder of the value definitions. |
| `company-location` | Country of the employer's main office or contracting branch, as an ISO 3166 country code. |
| `company-size` | Average company workforce: S = fewer than 50 employees; M = 50–250 employees; L = more than 250 employees. |

Students may flexibly apply methods covered in class, including Multiple Linear Regression, Polynomial Regression, Ridge Regression, LASSO Regression, Binary Logistic Regression, and Factorial ANOVA.

### 3.2 Research questions

1. **Salary forecasting and key-driver identification:** How accurately can `salary-in-usd` be predicted globally, and which factors play crucial roles in determining income?
2. **Impact and multi-factor interaction analysis:** Are salary differences across experience levels, company sizes, or geographic locations statistically significant? Do these factors act independently, or do they interact in shaping compensation?
3. **Top-25% income probability prediction:** Which attributes, such as job role, employment type, and experience level, increase or decrease the probability of entering the top 25% salary bracket? How effectively can Logistic Regression predict this probability?

### 3.3 Required tasks

#### 1. Data preprocessing

- Check for and handle missing values, duplicate records, and potential outliers.
- Group granular `job-title` values into meaningful major categories, for example:
  - Data Analyst;
  - Data Scientist;
  - Data Engineer;
  - Machine Learning/AI Engineer;
  - Management/Lead.
- Encode categorical variables using Ordinal or One-Hot Encoding and scale numerical features as necessary.

#### 2. Exploratory data analysis

- Produce descriptive statistics and visualizations to understand the distribution of `salary-in-usd`.
- Visualize relationships between salary and key factors:
  - Job category;
  - Experience level;
  - Employment type;
  - Remote-work ratio;
  - Company size;
  - Location.

#### 3. Inferential statistics and Factorial ANOVA

Select and justify suitable statistical techniques to:

- Fit a Multi-Factor ANOVA (Factorial ANOVA) model that evaluates mean salary differences across groups and assesses both main and interaction effects on `salary-in-usd`, such as:
  - Experience Level × Company Size;
  - Experience Level × Job Category.
- Test ANOVA assumptions:
  - Normality of residuals;
  - Homogeneity of variance.
- Propose remedies if any ANOVA assumption is violated.
- Analyze salary trends over `work-year`.

#### 4. Continuous salary regression modeling

- Partition the data into training and testing sets using an appropriate split ratio.
- Construct at least **two continuous regression models** to predict `salary-in-usd`, for example:
  - Multiple Linear Regression;
  - Polynomial Regression;
  - Ridge Regression;
  - LASSO Regression.

#### 5. Binary Logistic Regression modeling

- Create a binary target variable `is-top-tier` using the 75th percentile, \(Q_3\), of `salary-in-usd`:
  - \(Y = 1\) when salary is in the highest-earning 25%;
  - \(Y = 0\) otherwise.
- Fit a Binary Logistic Regression model to estimate the probability of reaching the top-tier salary bracket.
- Interpret estimated coefficients using Odds Ratios, \(\exp(\beta)\), to identify factors that significantly increase or decrease the likelihood of achieving a high salary.

#### 6. Model evaluation and comparison

- Evaluate continuous regression models using:
  - RMSE;
  - MAE;
  - \(R^2\).
- Evaluate the Logistic Regression model using:
  - Accuracy;
  - Precision;
  - Recall;
  - F1-Score;
  - ROC-AUC.
- Select the best model for each task and justify the selection.

#### 7. Interpretation and recommendations

- Interpret the significance and impact of key variables in the selected models.
- Propose possible model improvements or alternative analytical approaches that could improve predictive performance.

## 4. Activity 2 — Group-selected dataset (4 points)

### 4.1 Dataset selection

- Select a dataset on a topic chosen by the group.
- Real-world data from experiments, surveys, or projects in the students' own major is encouraged.
- Alternatively, datasets may be obtained from sources such as:
  - [UCI Machine Learning Repository](https://archive.ics.uci.edu/ml/datasets);
  - [Kaggle Datasets](https://www.kaggle.com/datasets).
- The dataset must contain at least:
  - **2 categorical variables**;
  - **4 numerical variables**.

### 4.2 Required tasks

1. Describe and clean the dataset, if necessary.
2. Perform descriptive statistics.
3. Apply appropriate models studied in the course to answer the group's proposed research questions.
4. Analyze and interpret the results.
5. Discuss the findings, draw conclusions, and propose recommendations where appropriate.

## 5. Final compliance checklist

- [ ] The report is no longer than 60 pages, excluding appendices.
- [ ] The cover page lists every member's full name and Student ID.
- [ ] All analysis is performed in R/RStudio.
- [ ] The report includes every required structural and analytical section.
- [ ] Activity 1 addresses all three research questions and seven required task groups.
- [ ] Activity 1 includes at least two continuous regression models and one Binary Logistic Regression model.
- [ ] Both continuous and classification models are evaluated with all required metrics.
- [ ] Activity 2 uses at least two categorical and four numerical variables.
- [ ] The report explains individual member contributions.
- [ ] The compressed Moodle submission includes the PDF report, R code folder, and data folder.
- [ ] All submitted work is written in the group's own words and reflects the group's own understanding.
- [ ] The compressed file is submitted by August 30, 2026.
