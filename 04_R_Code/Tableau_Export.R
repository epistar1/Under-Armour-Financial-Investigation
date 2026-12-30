# =============================================================================
# Under Armour Financial Investigation | Epiphane Goussi
# Tableau_Export.R
#
# Purpose: Export the final analytical datasets used by the Tableau workbook.
# Inputs: annual, quarterly, competitor and revenue-scenario datasets produced
# by the preceding scripts in the same R session.
# Outputs: Five CSV files in 04_Tableau_Data.
# Run: Last, from the project root, after all six analytical scripts.
# =============================================================================

library(dplyr)

# 1. Consolidate quarterly indicators into a single dataset for Tableau.
UA_Quarterly_Complete <- UA_Quarterly_Analysis %>%
  left_join(
    UA_Operating_Analysis %>%
      select(Period, Operating_Income, Operating_Expenses,
             Operating_Expense_Ratio, Operating_Margin),
    by = "Period"
  ) %>%
  left_join(
    UA_AR_Analysis %>%
      select(Period, Accounts_Receivable, AR_YoY_Growth, AR_Growth_Gap),
    by = "Period"
  ) %>%
  left_join(
    UA_Inventory_Analysis %>%
      select(Period, Inventory, Inventory_YoY_Growth, Inventory_Growth_Gap),
    by = "Period"
  ) %>%
  left_join(
    UA_Cashflow_Analysis %>%
      select(Period, Operating_Cash_Flow, OCF_Margin, OCF_Margin_Change),
    by = "Period"
  ) %>%
  arrange(Year, Quarter)

# 2. Validate observation counts and unique identifiers before writing.
assert_unique(UA_Financials, "Year", "Annual financials", 8L)
assert_unique(UA_Analysis, "Year", "Annual analysis", 8L)
assert_unique(Peer_Benchmark, c("Company", "Year"), "Peer benchmark", 24L)
assert_unique(UA_Revenue_Scenario, "Period", "Revenue scenario", 32L)
assert_unique(UA_Quarterly_Complete, "Period", "Quarterly analysis", 32L)

# 3. Preserve the original filenames and column names used by Tableau.
# Missing first-year growth observations are exported as empty cells.
dir.create("04_Tableau_Data", showWarnings = FALSE, recursive = TRUE)

tableau_datasets <- list(
  UA_Annual_Financials = UA_Financials,
  UA_Annual_Analysis = UA_Analysis,
  Peer_Benchmark = Peer_Benchmark,
  UA_Revenue_Scenario = UA_Revenue_Scenario,
  UA_Quarterly_Analysis = UA_Quarterly_Complete
)

for (dataset in names(tableau_datasets)) {
  path <- file.path("04_Tableau_Data", paste0(dataset, ".csv"))
  write.csv(tableau_datasets[[dataset]], path, row.names = FALSE, na = "")
  message("Saved ", path, " (", nrow(tableau_datasets[[dataset]]), " rows).")
}
