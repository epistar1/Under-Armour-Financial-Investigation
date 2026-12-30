# =============================================================================
# Under Armour Financial Investigation | Epiphane Goussi
# 05_Competitor_Benchmarking.R
#
# Purpose: Compare Under Armour with Nike and Adidas using annual financial
# indicators for 2012–2019, with particular attention to the 2015 growth gaps.
# Inputs: UA_Financials; Nike SEC Company Facts (CIK 320187); manually recorded
# Nike inventory and Adidas figures from the original research.
# Output: Peer_Benchmark (exported to Tableau by Tableau_Export.R).
# Run: After scripts 01–04, in the same R session.
# Units: USD millions for Under Armour and Nike; EUR millions for Adidas.
#        Cross-company comparison uses percentages and percentage points.
# =============================================================================

library(httr)
library(jsonlite)
library(dplyr)

if (!nzchar(Sys.getenv("SEC_USER_AGENT"))) {
  stop("Configure SEC_USER_AGENT with your name and contact email before requesting SEC data.")
}

# 1. Retrieve Nike's SEC company facts and annual observations.
nike_url <- "https://data.sec.gov/api/xbrl/companyfacts/CIK0000320187.json"
nike_response <- GET(nike_url, user_agent(Sys.getenv("SEC_USER_AGENT")))
stop_for_status(nike_response)

NIKE <- fromJSON(content(nike_response, as = "text", encoding = "UTF-8"))
nike_financial_data <- NIKE$facts$`us-gaap`

nike_tags <- c(
  "SalesRevenueNet", "RevenueFromContractWithCustomerExcludingAssessedTax",
  "CostOfRevenue", "GrossProfit", "SellingGeneralAndAdministrativeExpense",
  "AccountsReceivableNetCurrent", "InventoryNet",
  "NetCashProvidedByUsedInOperatingActivities"
)

# Nike's fiscal year ends May 31. Select the earliest qualifying annual fact
# for each accounting tag and fiscal year, as in the original analysis.
nike_annual <- collect_usd_facts(nike_financial_data, nike_tags) %>%
  mutate(Year = as.integer(substr(end, 1, 4)),
         Expected_Start = paste0(Year - 1, "-06-01")) %>%
  filter(form == "10-K", Year %in% 2012:2019,
         end == paste0(Year, "-05-31"), fy == Year, fp == "FY") %>%
  filter(Tag %in% c("AccountsReceivableNetCurrent", "InventoryNet") |
           start == Expected_Start) %>%
  group_by(Year, Tag) %>%
  filter(filed == min(filed)) %>%
  ungroup() %>%
  transmute(Year, Tag, Value_Millions = val / 1000000, filed, accn) %>%
  distinct() %>%
  arrange(Year, Tag)

# 2. Consolidate Nike's financial data by fiscal year.
# Retain the original manually recorded Nike inventory values.
nike_inventory <- tibble(
  Year = 2012:2019,
  Inventory = c(3350, 3434, 3947, 4337, 4838, 5055, 5261, 5622)
)

NIKE_Financials <- nike_annual %>%
  group_by(Year) %>%
  summarise(
    Revenue = single_value(
      Value_Millions[Tag %in% c("SalesRevenueNet",
                                 "RevenueFromContractWithCustomerExcludingAssessedTax")],
      "Nike revenue"
    ),
    Gross_Profit = single_value(Value_Millions[Tag == "GrossProfit"], "Nike gross profit"),
    Operating_Expenses = single_value(
      Value_Millions[Tag == "SellingGeneralAndAdministrativeExpense"],
      "Nike selling, general and administrative expenses"
    ),
    Accounts_Receivable = single_value(
      Value_Millions[Tag == "AccountsReceivableNetCurrent"], "Nike receivables"
    ),
    Operating_Cash_Flow = single_value(
      Value_Millions[Tag == "NetCashProvidedByUsedInOperatingActivities"], "Nike operating cash flow"
    ),
    .groups = "drop"
  ) %>%
  left_join(nike_inventory, by = "Year") %>%
  mutate(
    COGS = Revenue - Gross_Profit,
    # This is a calculated proxy, not a separately reported operating income tag.
    Operating_Income_Proxy = Gross_Profit - Operating_Expenses
  ) %>%
  arrange(Year)

assert_unique(NIKE_Financials, "Year", "Nike financials", 8L)

Nike_Benchmark <- NIKE_Financials %>%
  transmute(
    Company = "Nike", Year, Revenue,
    Operating_Profit = Operating_Income_Proxy,
    Accounts_Receivable, Inventory, Operating_Cash_Flow
  )

UA_Benchmark <- UA_Financials %>%
  transmute(
    Company = "Under Armour", Year,
    Revenue = Revenue_Original, Operating_Profit = Operating_Income,
    Accounts_Receivable, Inventory, Operating_Cash_Flow
  )

# 3. Retain Adidas annual figures recorded in the original research.
# These amounts are in EUR millions; no currency conversion is applied.
Adidas_Benchmark <- tibble(
  Company = "Adidas",
  Year = 2012:2019,
  Revenue = c(14883, 14492, 14534, 16915, 19291, 21218, 21915, 23640),
  Operating_Profit = c(920, 1202, 883, 1059, 1491, 2070, 2368, 2660),
  Accounts_Receivable = c(1688, 1809, 1946, 2049, 2200, 2315, 2418, 2625),
  Inventory = c(2486, 2634, 2526, 3113, 3763, 3692, 3445, 4085),
  Operating_Cash_Flow = c(942, 634, 701, 1090, 1348, 1648, 2646, 2819)
)

# 4. Calculate comparable financial indicators for all three companies.
# Compare ratios, not absolute monetary amounts. Fiscal-year end dates differ.
Peer_Financials <- bind_rows(UA_Benchmark, Nike_Benchmark, Adidas_Benchmark) %>%
  arrange(Company, Year) %>%
  as_tibble()

assert_unique(Peer_Financials, c("Company", "Year"), "Peer financials", 24L)
stopifnot(!anyNA(Peer_Financials))

Peer_Benchmark <- Peer_Financials %>%
  group_by(Company) %>%
  arrange(Year, .by_group = TRUE) %>%
  mutate(
    Revenue_Growth = (Revenue / lag(Revenue) - 1) * 100,
    Operating_Margin = Operating_Profit / Revenue * 100,
    AR_Growth = (Accounts_Receivable / lag(Accounts_Receivable) - 1) * 100,
    Inventory_Growth = (Inventory / lag(Inventory) - 1) * 100,
    AR_Growth_Gap = AR_Growth - Revenue_Growth,
    Inventory_Growth_Gap = Inventory_Growth - Revenue_Growth,
    OCF_Margin = Operating_Cash_Flow / Revenue * 100
  ) %>%
  ungroup()

message("Peer benchmarking dataset prepared: ", nrow(Peer_Benchmark), " rows.")
