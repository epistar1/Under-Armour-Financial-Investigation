# =============================================================================
# Under Armour Financial Investigation | Epiphane Goussi
# 04_Quartely_Analysis.R
#
# Purpose: Evaluate quarterly revenue growth, profitability, receivable and
# inventory growth gaps, and operating cash flow from 2012 through 2019.
# Inputs: annual financials, quarterly revenue and original filing facts
# prepared by scripts 01–03.
# Output: UA_Cashflow_Analysis;
#         03_Cleaned_Data/UA_Quarterly_Analysis_2012_2019.csv.
# Run: After 03_Quartely_Data_Extraction.R, in the same R session.
# Units: USD millions; rates in percent; growth gaps in percentage points.
# =============================================================================

library(dplyr)

# 1. Compare each quarter with the corresponding quarter of the prior year.
UA_Quarterly_Analysis <- UA_Quarterly_Revenue_Complete %>%
  group_by(Quarter) %>%
  arrange(Year, .by_group = TRUE) %>%
  mutate(
    Previous_Year_Revenue = lag(Revenue),
    Revenue_Change = Revenue - Previous_Year_Revenue,
    Revenue_YoY_Growth = (Revenue_Change / Previous_Year_Revenue) * 100
  ) %>%
  ungroup() %>%
  arrange(Year, Quarter)

# 2. Derive Q4 gross profit and calculate quarterly gross margins.
UA_Q4_Gross_Profit <- UA_Financials %>%
  select(Year, Annual_Gross_Profit = Gross_Profit) %>%
  left_join(
    UA_Quarterly_Income %>%
      group_by(Year) %>%
      summarise(Nine_Month_Gross_Profit = sum(Gross_Profit), .groups = "drop"),
    by = "Year"
  ) %>%
  transmute(Year, Quarter = "Q4",
            Gross_Profit = Annual_Gross_Profit - Nine_Month_Gross_Profit)

UA_Quarterly_Gross_Profit <- bind_rows(
  UA_Quarterly_Income %>% select(Year, Quarter, Gross_Profit),
  UA_Q4_Gross_Profit
) %>%
  arrange(Year, Quarter)

assert_unique(UA_Quarterly_Gross_Profit, c("Year", "Quarter"), "Quarterly gross profit", 32L)

UA_Quarterly_Analysis <- UA_Quarterly_Analysis %>%
  left_join(UA_Quarterly_Gross_Profit, by = c("Year", "Quarter")) %>%
  mutate(Gross_Margin = Gross_Profit / Revenue * 100) %>%
  group_by(Quarter) %>%
  arrange(Year, .by_group = TRUE) %>%
  mutate(Gross_Margin_Change = Gross_Margin - lag(Gross_Margin)) %>%
  ungroup() %>%
  arrange(Year, Quarter)

# 3. Extract standalone operating income and derive Q4 from annual income.
operating_raw <- financial_data[["OperatingIncomeLoss"]]$units$USD

UA_Quarterly_Operating <- operating_raw %>%
  filter(form == "10-Q") %>%
  inner_join(quarterly_filings, by = c("accn", "filed")) %>%
  filter(start == quarter_start(Year, Quarter), end == quarter_end(Year, Quarter)) %>%
  transmute(Year, Quarter, Operating_Income = val / 1000000) %>%
  distinct() %>%
  arrange(Year, Quarter)

assert_unique(UA_Quarterly_Operating, c("Year", "Quarter"), "Quarterly operating income", 24L)

UA_Q4_Operating <- UA_Financials %>%
  select(Year, Annual_Operating_Income = Operating_Income) %>%
  left_join(
    UA_Quarterly_Operating %>%
      group_by(Year) %>%
      summarise(Nine_Month_Operating_Income = sum(Operating_Income), .groups = "drop"),
    by = "Year"
  ) %>%
  transmute(Year, Quarter = "Q4",
            Operating_Income = Annual_Operating_Income - Nine_Month_Operating_Income)

UA_Operating_Analysis <- UA_Quarterly_Analysis %>%
  left_join(bind_rows(UA_Quarterly_Operating, UA_Q4_Operating),
            by = c("Year", "Quarter")) %>%
  mutate(
    Operating_Margin = Operating_Income / Revenue * 100,
    Operating_Expenses = Gross_Profit - Operating_Income,
    Operating_Expense_Ratio = Operating_Expenses / Revenue * 100
  )

# 4. Extract period-end accounts receivable amounts and calculate growth gaps.
# Balance sheet quantities are point-in-time balances, not quarterly flows.
ar_raw <- financial_data[["AccountsReceivableNetCurrent"]]$units$USD

quarterly_stock <- function(raw) {
  quarterly_filings %>%
    inner_join(raw, by = c("accn", "filed")) %>%
    filter(form == "10-Q", end == quarter_end(Year, Quarter)) %>%
    transmute(Year, Quarter, Value_Millions = val / 1000000) %>%
    distinct() %>%
    arrange(Year, Quarter)
}

UA_Quarterly_AR <- quarterly_stock(ar_raw) %>%
  rename(Accounts_Receivable = Value_Millions)

assert_unique(UA_Quarterly_AR, c("Year", "Quarter"), "Quarterly receivables", 24L)

UA_Q4_AR <- UA_Financials %>%
  transmute(Year, Quarter = "Q4", Accounts_Receivable)

UA_Quarterly_AR_Complete <- bind_rows(UA_Quarterly_AR, UA_Q4_AR) %>%
  arrange(Year, Quarter)

UA_AR_Analysis <- UA_Operating_Analysis %>%
  left_join(UA_Quarterly_AR_Complete, by = c("Year", "Quarter")) %>%
  group_by(Quarter) %>%
  arrange(Year, .by_group = TRUE) %>%
  mutate(
    AR_YoY_Growth = (Accounts_Receivable / lag(Accounts_Receivable) - 1) * 100,
    AR_Growth_Gap = AR_YoY_Growth - Revenue_YoY_Growth
  ) %>%
  ungroup() %>%
  arrange(Year, Quarter)

# 5. Extract period-end inventory and calculate growth gaps.
inventory_raw <- financial_data[["InventoryNet"]]$units$USD

UA_Quarterly_Inventory <- quarterly_stock(inventory_raw) %>%
  rename(Inventory = Value_Millions)

assert_unique(UA_Quarterly_Inventory, c("Year", "Quarter"), "Quarterly inventory", 24L)

UA_Q4_Inventory <- UA_Financials %>%
  transmute(Year, Quarter = "Q4", Inventory)

UA_Quarterly_Inventory_Complete <- bind_rows(UA_Quarterly_Inventory, UA_Q4_Inventory) %>%
  arrange(Year, Quarter)

UA_Inventory_Analysis <- UA_AR_Analysis %>%
  left_join(UA_Quarterly_Inventory_Complete, by = c("Year", "Quarter")) %>%
  group_by(Quarter) %>%
  arrange(Year, .by_group = TRUE) %>%
  mutate(
    Inventory_YoY_Growth = (Inventory / lag(Inventory) - 1) * 100,
    Inventory_Growth_Gap = Inventory_YoY_Growth - Revenue_YoY_Growth
  ) %>%
  ungroup() %>%
  arrange(Year, Quarter)

# 6. Convert cumulative cash flow to standalone quarterly cash flow.
UA_Quarterly_OCF_YTD <- quarterly_filings %>%
  inner_join(ocf_raw, by = c("accn", "filed")) %>%
  filter(
    form == "10-Q",
    start == paste0(Year, "-01-01"),
    end == quarter_end(Year, Quarter)
  ) %>%
  transmute(Year, Quarter, OCF_YTD = val / 1000000) %>%
  distinct() %>%
  arrange(Year, Quarter)

assert_unique(UA_Quarterly_OCF_YTD, c("Year", "Quarter"), "Year-to-date cash flow", 24L)

UA_Annual_OCF <- UA_Financials %>%
  transmute(Year, Quarter = "Q4", OCF_YTD = Operating_Cash_Flow)

UA_Quarterly_OCF <- bind_rows(UA_Quarterly_OCF_YTD, UA_Annual_OCF) %>%
  group_by(Year) %>%
  arrange(Quarter, .by_group = TRUE) %>%
  mutate(Operating_Cash_Flow = OCF_YTD - lag(OCF_YTD, default = 0)) %>%
  ungroup() %>%
  select(Year, Quarter, Operating_Cash_Flow)

UA_Cashflow_Analysis <- UA_Inventory_Analysis %>%
  left_join(UA_Quarterly_OCF, by = c("Year", "Quarter")) %>%
  mutate(OCF_Margin = Operating_Cash_Flow / Revenue * 100) %>%
  group_by(Quarter) %>%
  arrange(Year, .by_group = TRUE) %>%
  mutate(OCF_Margin_Change = OCF_Margin - lag(OCF_Margin)) %>%
  ungroup() %>%
  arrange(Year, Quarter)

# 7. Validate and export the complete quarterly analytical dataset.
assert_unique(UA_Cashflow_Analysis, "Period", "Quarterly analysis", 32L)
required_quarterly <- c(
  "Revenue", "Gross_Profit", "Operating_Income",
  "Accounts_Receivable", "Inventory", "Operating_Cash_Flow"
)
stopifnot(!anyNA(UA_Cashflow_Analysis[required_quarterly]))

write.csv(
  UA_Cashflow_Analysis,
  "03_Cleaned_Data/UA_Quarterly_Analysis_2012_2019.csv",
  row.names = FALSE
)
message("Quarterly analytical dataset saved: ", nrow(UA_Cashflow_Analysis), " rows.")
