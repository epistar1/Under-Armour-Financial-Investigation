# =============================================================================
# Under Armour Financial Investigation | Epiphane Goussi
# 02_Exploratory_Data_Analysis.R
#
# Purpose: Calculate annual financial indicators to assess revenue growth,
# profitability, working capital, cash conversion and borrowing (2012–2019).
# Input: 03_Cleaned_Data/UA_Financials_2012_2019.csv.
# Output: UA_Analysis (exported to Tableau by Tableau_Export.R).
# Run: After 01_Data_Extraction.R, from the project root.
# Units: Financial amounts in USD millions; growth rates and margins in percent;
#        differences between growth rates in percentage points.
# =============================================================================

library(dplyr)

UA_Financials <- read.csv(
  "03_Cleaned_Data/UA_Financials_2012_2019.csv"
) %>%
  as_tibble() %>%
  arrange(Year)

stopifnot(nrow(UA_Financials) == 8L, !anyDuplicated(UA_Financials$Year),
          identical(as.integer(UA_Financials$Year), 2012:2019))

# 1. Revenue growth.
# 2012 growth is unavailable because 2011 is outside the dataset.
UA_Analysis <- UA_Financials %>%
  mutate(
    Revenue_Change = Revenue_Original - lag(Revenue_Original),
    Revenue_Growth = (Revenue_Change / lag(Revenue_Original)) * 100
  )

# 2. Profitability margins.
UA_Analysis <- UA_Analysis %>%
  mutate(
    Gross_Margin = Gross_Profit / Revenue_Original * 100,
    Operating_Margin = Operating_Income / Revenue_Original * 100,
    Net_Margin = Net_Income / Revenue_Original * 100
  )

# 3. Accounts receivable growth and the growth gap relative to revenue.
UA_Analysis <- UA_Analysis %>%
  mutate(
    AR_Growth = (Accounts_Receivable / lag(Accounts_Receivable) - 1) * 100,
    AR_Revenue_Ratio = Accounts_Receivable / Revenue_Original * 100,
    AR_Growth_Gap = AR_Growth - Revenue_Growth
  )

# 4. Inventory growth and working capital efficiency.
UA_Analysis <- UA_Analysis %>%
  mutate(
    Inventory_Growth = (Inventory / lag(Inventory) - 1) * 100,
    Inventory_Revenue_Ratio = Inventory / Revenue_Original * 100,
    Inventory_Growth_Gap = Inventory_Growth - Revenue_Growth,
    Average_Inventory = (Inventory + lag(Inventory)) / 2,
    Inventory_Turnover = COGS / Average_Inventory,
    DIO = 365 / Inventory_Turnover
  )

# 5. Cash conversion and the difference between earnings and operating cash.
UA_Analysis <- UA_Analysis %>%
  mutate(
    OCF_Margin = Operating_Cash_Flow / Revenue_Original * 100,
    Accrual_Gap = Net_Income - Operating_Cash_Flow,
    FCF_Margin = Free_Cash_Flow / Revenue_Original * 100
  )

# 6. Borrowing and its relationship to total assets.
UA_Analysis <- UA_Analysis %>%
  mutate(
    Debt_Change = Long_Term_Debt - lag(Long_Term_Debt),
    Debt_Growth = (Long_Term_Debt / lag(Long_Term_Debt) - 1) * 100,
    LTD_Assets_Ratio = Long_Term_Debt / Total_Assets * 100
  )

message("Annual analytical dataset prepared: ", nrow(UA_Analysis), " rows.")
