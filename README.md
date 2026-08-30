# Applied Statistics Final Project 2026

This repository contains the final project for **Applied Statistics for Engineers and Scientists II**. The project applies statistical inference and predictive modeling in R to two datasets, combining exploratory analysis, hypothesis testing, model evaluation, and practical interpretation.

## Team Members

- Trinh Vo Nam Kiet — 24125013
- Tran Dang Le Huy — 24125057
- Cao Quang Hung — 241250xx

## Objectives

### Activity 1 — Data Science Job Salaries (6 points)

Analyze `ds-salaries.csv` to identify salary drivers, predict salaries, and classify professionals in the top 25% income group. The workflow includes:

- Preprocess and clean the data.
- Explore patterns through EDA.
- Test effects with factorial ANOVA.
- Build regression and classification models.
- Evaluate and interpret the results.

### Activity 2 — Group-selected Dataset (4 points)

Analyze a real-world dataset with at least two categorical and four numerical variables using descriptive statistics and appropriate course models to answer the group's research questions and provide practical conclusions.

## Folder Structure

```text
project/
├── setup.R                     # Install required R packages
├── activity1/                  # Activity 1 analysis
│   ├── dataset/                # Raw and cleaned datasets
│   ├── src/                    # R Markdown analysis source files
│   └── output/                 # Rendered analysis outputs
├── activity2/                  # Activity 2 analysis, datasets, and outputs
├── docs/                       # Project instructions and reference documents
│   └── FinalProject_2026.pdf
├── report/                     # Main LaTeX report and bibliography
│   ├── content/                # Report sections for Activities 1 and 2
│   ├── figures/                # Figures grouped by activity
│   ├── main.tex
│   ├── main.pdf
│   └── references.bib
└── README.md                   # Project overview and guide
```

## Setup

Install R, RStudio, and a LaTeX distribution, then install the required R packages from the project root:

```bash
Rscript setup.R
```
