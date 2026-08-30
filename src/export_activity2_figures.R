library(ggplot2)
library(dplyr)
library(scales)
library(tidyr)
library(gridExtra)

fig_dir <- file.path("report", "figures", "activity2")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)

df <- read.csv("activity2/dataset/laptop_price_clean.csv", stringsAsFactors = FALSE)

save_pdf <- function(p, filename, width, height) {
  ggsave(
    filename = file.path(fig_dir, filename),
    plot = p,
    width = width,
    height = height,
    units = "in",
    dpi = 300
  )
}

# Price distribution
price_hist <- ggplot(df, aes(x = Price_euros)) +
  geom_histogram(aes(y = after_stat(density)), bins = 35, fill = "#2563EB", alpha = 0.8, color = "white") +
  geom_density(color = "#1F2937", linewidth = 1) +
  scale_x_continuous(labels = label_dollar(prefix = "€")) +
  labs(title = "Distribution of Price_euros", x = "Price (euros)", y = "Density") +
  theme_minimal(base_size = 11)

log_price_hist <- ggplot(df, aes(x = log(Price_euros))) +
  geom_histogram(aes(y = after_stat(density)), bins = 35, fill = "#7C3AED", alpha = 0.8, color = "white") +
  geom_density(color = "#111827", linewidth = 1) +
  labs(title = "Log-Price Distribution", x = "log(Price)", y = "Density") +
  theme_minimal(base_size = 11)

save_pdf(grid.arrange(price_hist, log_price_hist, ncol = 2), "price_distributions.pdf", 10, 4.5)

# TypeName boxplot
order_type <- df %>%
  group_by(TypeName) %>%
  summarise(median = median(Price_euros), .groups = "drop") %>%
  arrange(median)

df$TypeName <- factor(df$TypeName, levels = order_type$TypeName)

p_type <- ggplot(df, aes(x = TypeName, y = Price_euros, fill = TypeName)) +
  geom_boxplot(width = 0.7, outlier.alpha = 0.7) +
  scale_y_continuous(labels = label_dollar(prefix = "€")) +
  coord_flip() +
  labs(title = "Laptop price by TypeName", x = "Laptop type", y = "Price (euros)") +
  theme_minimal(base_size = 10) +
  theme(legend.position = "none")

save_pdf(p_type, "price_typename.pdf", 8, 5)

# Touchscreen + IPS
p_touch <- ggplot(df, aes(x = Touchscreen, y = Price_euros, fill = Touchscreen)) +
  geom_boxplot(width = 0.6, alpha = 0.8) +
  scale_y_continuous(labels = label_dollar(prefix = "€")) +
  labs(title = "Price by Touchscreen", x = "Touchscreen", y = "Price (euros)") +
  theme_minimal(base_size = 11)

p_ips <- ggplot(df, aes(x = Ips, y = Price_euros, fill = Ips)) +
  geom_boxplot(width = 0.6, alpha = 0.8) +
  scale_y_continuous(labels = label_dollar(prefix = "€")) +
  labs(title = "Price by IPS Panel", x = "IPS", y = "Price (euros)") +
  theme_minimal(base_size = 11)

save_pdf(grid.arrange(p_touch, p_ips, ncol = 2), "price_touchscreen_ips.pdf", 8, 4.5)

# Interaction
interaction_df <- df %>% mutate(Touchscreen_Ips = interaction(Touchscreen, Ips, sep = " / "))

p_int <- ggplot(interaction_df, aes(x = Touchscreen_Ips, y = Price_euros, fill = Touchscreen_Ips)) +
  geom_boxplot(width = 0.7, alpha = 0.8, outlier.alpha = 0.7) +
  scale_y_continuous(labels = label_dollar(prefix = "€")) +
  labs(title = "Price by Touchscreen and IPS status", x = "Touchscreen / IPS", y = "Price (euros)") +
  theme_minimal(base_size = 10) +
  theme(
    legend.position = "none",
    plot.margin = margin(t = 10, r = 25, b = 10, l = 10, unit = "pt")
  ) +
  coord_flip()

save_pdf(p_int, "touchscreen_ips_interaction.pdf", 7, 5)

# Correlation heatmap
num_vars <- df %>%
  select(
    Price = Price_euros,
    Inches,
    Ram,
    Weight,
    Storage = TotalStorageGb,
    SSD = SsdGb,
    CPU = CpuGhz,
    Width = ScreenWidth,
    Height = ScreenHeight
  )

corr <- round(cor(num_vars, use = "complete.obs"), 2)
corr_df <- corr %>%
  as.data.frame() %>%
  tibble::rownames_to_column(var = "Variable") %>%
  tidyr::pivot_longer(-Variable, names_to = "OtherVariable", values_to = "Correlation")

p_corr <- ggplot(corr_df, aes(x = OtherVariable, y = Variable, fill = Correlation)) +
  geom_tile(color = "white") +
  scale_fill_gradient2(
    low = "#1D4ED8",
    mid = "#F8FAFC",
    high = "#DC2626",
    midpoint = 0,
    limits = c(-1, 1)
  ) +
  labs(title = "Correlation heatmap of laptop price drivers", x = NULL, y = NULL, fill = "Correlation") +
  theme_minimal(base_size = 10) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

save_pdf(p_corr, "correlation_heatmap.pdf", 9, 8)

# Main scatterplots
plot_ram <- ggplot(df, aes(x = Ram, y = Price_euros, color = TypeName)) +
  geom_point(alpha = 0.65) +
  geom_smooth(method = "lm", se = FALSE, color = "#111827", aes(group = 1)) +
  labs(title = "Price vs RAM", x = "RAM (GB)", y = "Price (euros)") +
  theme_minimal(base_size = 10)

plot_cpu <- ggplot(df, aes(x = CpuGhz, y = Price_euros, color = TypeName)) +
  geom_point(alpha = 0.65) +
  geom_smooth(method = "lm", se = FALSE, color = "#111827", aes(group = 1)) +
  labs(title = "Price vs CPU GHz", x = "CPU clock speed (GHz)", y = "Price (euros)") +
  theme_minimal(base_size = 10)

plot_inches <- ggplot(df, aes(x = Inches, y = Price_euros, color = TypeName)) +
  geom_point(alpha = 0.65) +
  geom_smooth(method = "lm", se = FALSE, color = "#111827", aes(group = 1)) +
  labs(title = "Price vs Screen Size", x = "Screen size (inches)", y = "Price (euros)") +
  theme_minimal(base_size = 10)

plot_weight <- ggplot(df, aes(x = Weight, y = Price_euros, color = TypeName)) +
  geom_point(alpha = 0.65) +
  geom_smooth(method = "lm", se = FALSE, color = "#111827", aes(group = 1)) +
  labs(title = "Price vs Weight", x = "Weight (kg)", y = "Price (euros)") +
  theme_minimal(base_size = 10)

save_pdf(plot_ram, "scatter_ram.pdf", 6, 4.5)
save_pdf(plot_cpu, "scatter_cpu.pdf", 6, 4.5)
save_pdf(plot_inches, "scatter_inches.pdf", 6, 4.5)
save_pdf(plot_weight, "scatter_weight.pdf", 6, 4.5)

# Composition figures
company_counts <- df %>% count(Company, sort = TRUE)
p_brand <- ggplot(company_counts, aes(x = reorder(Company, n), y = n, fill = Company)) +
  geom_col() +
  coord_flip() +
  labs(title = "Laptop distribution by company", x = "Company", y = "Count") +
  theme_minimal(base_size = 10) +
  theme(legend.position = "none")

save_pdf(p_brand, "brand_distribution.pdf", 8, 4.5)

opsys_counts <- df %>% count(OpSys, sort = TRUE)
p_os <- ggplot(opsys_counts, aes(x = reorder(OpSys, n), y = n, fill = OpSys)) +
  geom_col() +
  coord_flip() +
  labs(title = "Laptop distribution by operating system", x = "Operating system", y = "Count") +
  theme_minimal(base_size = 10) +
  theme(legend.position = "none")

save_pdf(p_os, "os_distribution.pdf", 8, 4)

files <- sort(list.files(fig_dir, pattern = "\\.pdf$", full.names = FALSE))
cat("Generated files:\n")
cat(paste(files, collapse = "\n"))
cat("\nTotal = ", length(files), "\n", sep = "")
