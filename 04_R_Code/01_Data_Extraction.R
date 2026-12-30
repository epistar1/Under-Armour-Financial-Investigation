# =============================================================================
# Under Armour Financial Investigation | Epiphane Goussi
# 01_Data_Extraction.R
#
# Purpose: Build the 2012–2019 annual financial dataset using SEC EDGAR XBRL
# company facts and the original annual filing accession numbers.
# Inputs: SEC company facts for Under Armour (CIK 1336917); manually recorded
# original and revised annual revenue values from the research.
# Outputs: UA_Financials; 03_Cleaned_Data/UA_Financials_2012_2019.csv.
#          financial_data and original_filings are used by later scripts.
# Run: First, from the project root. Configure SEC_USER_AGENT privately.
# Units: USD millions for financial amounts.
# =============================================================================

library(httr)
library(jsonlite)
library(dplyr)

if (!nzchar(Sys.getenv("SEC_USER_AGENT"))) {
  stop("Configure SEC_USER_AGENT with your name and contact email before requesting SEC data.")
}

# 1. Download the SEC Company Facts dataset.
url <- "https://data.sec.gov/api/xbrl/companyfacts/CIK0001336917.json"
response <- GET(url, user_agent(Sys.getenv("SEC_USER_AGENT")))
stop_for_status(response)

UA <- fromJSON(content(response, as = "text", encoding = "UTF-8"))
financial_data <- UA$facts$`us-gaap`

# Collect USD observations from the requested tags. Some alternative tags may
# not exist in the company facts; omit those rather than creating false records.
collect_usd_facts <- function(facts, tags) {
  bind_rows(lapply(tags, function(tag) {
    data <- facts[[tag]]$units$USD
    if (is.null(data) || nrow(data) == 0) {
      return(NULL)
    }
    data$Tag <- tag
    data
  }))
}

# Require a single distinct value. Stop on conflicting observations instead of
# silently selecting one of several potentially different filing values.
single_value <- function(values, label, allow_missing = FALSE) {
  values <- unique(values[!is.na(values)])
  if (length(values) == 0L && allow_missing) {
    return(NA_real_)
  }
  if (length(values) != 1L) {
    stop(sprintf("%s: expected one value, found %d.", label, length(values)),
         call. = FALSE)
  }
  as.numeric(values)
}

assert_unique <- function(data, keys, label, expected_rows = NULL) {
  if (!all(keys %in% names(data))) {
    stop(sprintf("%s: missing key columns.", label), call. = FALSE)
  }
  if (anyNA(data[keys]) || anyDuplicated(data[keys]) > 0L) {
    stop(sprintf("%s: missing or duplicate keys.", label), call. = FALSE)
  }
  if (!is.null(expected_rows) && nrow(data) != expected_rows) {
    stop(sprintf("%s: expected %d rows, found %d.",
                 label, expected_rows, nrow(data)), call. = FALSE)
  }
  invisible(data)
}

# 2. Identify original annual filings and document the revenue series.
original_filings <- tibble(
  Year = 2012:2019,
  accn = c(
    "0001336917-13-000011",
    "0001336917-14-000008",
    "0001336917-15-000006",
    "0001336917-16-000064",
    "0001336917-17-000017",
    "0001336917-18-000009",
    "0001336917-19-000011",
    "0001336917-20-000010"
  )
)

# Preserve the manually recorded original and revised revenue series.
# The investigation uses Revenue_Original, not the subsequently revised series.
UA_Revenue <- tibble(
  Year = 2012:2019,
  Revenue_Original = c(
    1834.921, 2332.051, 3084.370, 3963.313,
    4825.335, 4976.553, 5193.185, 5267.132
  ),
  Revenue_Revised = c(
    1834.921, 2332.051, 3084.370, 3963.313,
    4833.338, 4989.244, 5193.185, 5267.132
  )
) %>%
  mutate(Revenue_Adjustment = Revenue_Revised - Revenue_Original)

# Keep candidate observations for inspecting the accounting tags and filing dates.
revenue_tags <- c(
  "Revenues",
  "SalesRevenueNet",
  "RevenueFromContractWithCustomerExcludingAssessedTax"
)

annual_flow_facts <- function(data) {
  data %>%
    mutate(
      start = as.Date(start),
      end = as.Date(end),
      filed = as.Date(filed),
      Year = as.integer(format(end, "%Y")),
      Duration = as.integer(end - start) + 1
    ) %>%
    filter(
      form == "10-K",
      Year %in% 2012:2019,
      Duration %in% c(365, 366),
      format(start, "%m-%d") == "01-01",
      format(end, "%m-%d") == "12-31"
    )
}

revenue_annual <- collect_usd_facts(financial_data, revenue_tags) %>%
  annual_flow_facts() %>%
  select(Year, Tag, val, filed, accn) %>%
  arrange(Year, filed, Tag)

# 3. Extract income statement amounts from the original annual filings.
income_tags <- c(
  "GrossProfit", "OperatingIncomeLoss", "NetIncomeLoss"
)

income_annual <- collect_usd_facts(financial_data, income_tags) %>%
  annual_flow_facts() %>%
  inner_join(original_filings, by = c("Year", "accn")) %>%
  mutate(Value_Millions = val / 1000000) %>%
  select(Year, Tag, Value_Millions, filed, accn)

UA_Income <- income_annual %>%
  group_by(Year) %>%
  summarise(
    Gross_Profit = single_value(Value_Millions[Tag == "GrossProfit"], "Gross profit"),
    Operating_Income = single_value(Value_Millions[Tag == "OperatingIncomeLoss"], "Operating income"),
    Net_Income = single_value(Value_Millions[Tag == "NetIncomeLoss"], "Net income"),
    .groups = "drop"
  )

UA_Income <- UA_Revenue %>%
  left_join(UA_Income, by = "Year") %>%
  mutate(COGS = Revenue_Original - Gross_Profit) %>%
  select(Year, Revenue_Original, COGS, Gross_Profit, Operating_Income, Net_Income)

# 4. Extract December 31 balance sheet observations.
balance_tags <- c(
  "AccountsReceivableNetCurrent", "AccountsReceivableNet", "InventoryNet",
  "Assets", "AssetsCurrent", "LongTermDebtCurrent",
  "LongTermDebtNoncurrent", "LongTermDebt"
)

balance_annual <- collect_usd_facts(financial_data, balance_tags) %>%
  mutate(end = as.Date(end), Year = as.integer(format(end, "%Y"))) %>%
  filter(
    form == "10-K",
    Year %in% 2012:2019,
    format(end, "%m-%d") == "12-31"
  ) %>%
  inner_join(original_filings, by = c("Year", "accn")) %>%
  mutate(Value_Millions = val / 1000000) %>%
  select(Year, Tag, Value_Millions, filed, accn)

# Long_Term_Debt preserves the reported LongTermDebt tag used in the investigation.
# Debt_Difference is a diagnostic, not a substitution for the reported balance.
UA_Balance <- balance_annual %>%
  group_by(Year) %>%
  summarise(
    Accounts_Receivable = single_value(Value_Millions[Tag == "AccountsReceivableNetCurrent"], "Accounts receivable"),
    Inventory = single_value(Value_Millions[Tag == "InventoryNet"], "Inventory"),
    Total_Assets = single_value(Value_Millions[Tag == "Assets"], "Total assets"),
    Current_Assets = single_value(Value_Millions[Tag == "AssetsCurrent"], "Current assets"),
    Long_Term_Debt = single_value(Value_Millions[Tag == "LongTermDebt"], "Long-term debt"),
    LTD_Current = single_value(Value_Millions[Tag == "LongTermDebtCurrent"], "Current debt component", allow_missing = TRUE),
    LTD_Noncurrent = single_value(Value_Millions[Tag == "LongTermDebtNoncurrent"], "Noncurrent debt component", allow_missing = TRUE),
    .groups = "drop"
  ) %>%
  mutate(Debt_Difference = Long_Term_Debt - (LTD_Current + LTD_Noncurrent))

# 5. Extract operating cash flow and capital expenditures.
cashflow_tags <- c(
  "NetCashProvidedByUsedInOperatingActivities",
  "PaymentsToAcquirePropertyPlantAndEquipment"
)

cashflow_annual <- collect_usd_facts(financial_data, cashflow_tags) %>%
  annual_flow_facts() %>%
  inner_join(original_filings, by = c("Year", "accn")) %>%
  mutate(Value_Millions = val / 1000000) %>%
  select(Year, Tag, Value_Millions, filed, accn)

UA_OCF <- cashflow_annual %>%
  filter(Tag == "NetCashProvidedByUsedInOperatingActivities") %>%
  group_by(Year) %>%
  summarise(Operating_Cash_Flow = single_value(Value_Millions, "Operating cash flow"),
            .groups = "drop") %>%
  arrange(Year)

UA_Capex <- cashflow_annual %>%
  filter(Tag == "PaymentsToAcquirePropertyPlantAndEquipment") %>%
  group_by(Year) %>%
  summarise(Capital_Expenditures = single_value(Value_Millions, "Capital expenditures"),
            .groups = "drop")

UA_Cashflow <- UA_OCF %>%
  left_join(UA_Capex, by = "Year") %>%
  mutate(Free_Cash_Flow = Operating_Cash_Flow - Capital_Expenditures)

# 6. Consolidate, validate and export the annual financial statements.
assert_unique(UA_Income, "Year", "Annual income statement", 8L)
assert_unique(UA_Balance, "Year", "Annual balance sheet", 8L)
assert_unique(UA_Cashflow, "Year", "Annual cash flow", 8L)

UA_Financials <- UA_Income %>%
  left_join(UA_Balance, by = "Year") %>%
  left_join(UA_Cashflow, by = "Year") %>%
  arrange(Year) %>%
  as_tibble()

assert_unique(UA_Financials, "Year", "Master annual dataset", 8L)
stopifnot(identical(UA_Financials$Year, 2012:2019))
required_financials <- c(
  "Revenue_Original", "COGS", "Gross_Profit", "Operating_Income", "Net_Income",
  "Accounts_Receivable", "Inventory", "Total_Assets", "Current_Assets",
  "Long_Term_Debt", "Operating_Cash_Flow", "Capital_Expenditures", "Free_Cash_Flow"
)
stopifnot(!anyNA(UA_Financials[required_financials]))

dir.create("03_Cleaned_Data", showWarnings = FALSE, recursive = TRUE)
write.csv(
  UA_Financials,
  "03_Cleaned_Data/UA_Financials_2012_2019.csv",
  row.names = FALSE
)
message("Annual financial dataset saved: ", nrow(UA_Financials), " rows.")
