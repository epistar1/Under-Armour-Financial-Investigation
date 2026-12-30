# =============================================================================
# Under Armour Financial Investigation | Epiphane Goussi
# 03_Quartely_Data_Extraction.R
#
# Purpose: Reconstruct quarterly revenue from original SEC filings, deriving
# Q1–Q3 from gross profit plus cost of goods sold and Q4 from annual revenue
# less the first nine months. Retain the original filing identification.
# Inputs: financial_data and UA_Financials from scripts 01 and 02.
# Outputs: UA_Quarterly_Income, quarterly_filings, UA_Quarterly_Revenue_Complete;
#          03_Cleaned_Data/UA_Quarterly_Revenue_2012_2019.csv.
# Run: After scripts 01 and 02, in the same R session.
# Units: USD millions.
# =============================================================================

library(dplyr)

# 1. Identify original quarterly filings using year-to-date cash flow facts.
quarter_start <- function(year, quarter) {
  paste0(year, "-", c(Q1 = "01-01", Q2 = "04-01",
                       Q3 = "07-01", Q4 = "10-01")[quarter])
}

quarter_end <- function(year, quarter) {
  paste0(year, "-", c(Q1 = "03-31", Q2 = "06-30",
                       Q3 = "09-30", Q4 = "12-31")[quarter])
}

quarter_from_end <- function(end) {
  case_when(
    substr(end, 6, 10) == "03-31" ~ "Q1",
    substr(end, 6, 10) == "06-30" ~ "Q2",
    substr(end, 6, 10) == "09-30" ~ "Q3"
  )
}

ocf_raw <- financial_data[["NetCashProvidedByUsedInOperatingActivities"]]$units$USD

quarterly_filings <- ocf_raw %>%
  mutate(Year = as.integer(substr(end, 1, 4)),
         Quarter = quarter_from_end(end)) %>%
  filter(
    form == "10-Q",
    Year %in% 2012:2019,
    fy == Year,
    fp == Quarter,
    start == paste0(Year, "-01-01")
  ) %>%
  select(Year, Quarter, accn, filed) %>%
  distinct() %>%
  arrange(Year, Quarter)

assert_unique(quarterly_filings, c("Year", "Quarter"), "Quarterly filings", 24L)

# 2. Isolate standalone three-month facts in the identified original filings.
quarterly_flow_facts <- function(data) {
  data %>%
    mutate(Year = as.integer(substr(end, 1, 4)),
           Quarter = quarter_from_end(end)) %>%
    filter(form == "10-Q", Year %in% 2012:2019,
           !is.na(Quarter), start == quarter_start(Year, Quarter)) %>%
    inner_join(quarterly_filings, by = c("Year", "Quarter", "accn", "filed"))
}

# Retain reported revenue candidates for inspection. The quarterly revenue
# series used in the investigation is derived from COGS plus gross profit.
quarterly_revenue_candidates <- collect_usd_facts(financial_data, revenue_tags) %>%
  quarterly_flow_facts() %>%
  transmute(Year, Quarter, Tag, Revenue_Millions = val / 1000000, filed, accn) %>%
  distinct() %>%
  arrange(Year, Quarter, Tag)

quarterly_income_tags <- c(
  "GrossProfit", "CostOfRevenue", "CostOfGoodsSold", "CostOfGoodsAndServicesSold"
)

quarterly_income_candidates <- collect_usd_facts(financial_data, quarterly_income_tags) %>%
  quarterly_flow_facts() %>%
  transmute(Year, Quarter, Tag, Value_Millions = val / 1000000, filed, accn) %>%
  distinct() %>%
  arrange(Year, Quarter, Tag)

# Use the same COGS tags selected in the original investigation.
UA_Quarterly_Income <- quarterly_income_candidates %>%
  group_by(Year, Quarter) %>%
  summarise(
    Gross_Profit = single_value(Value_Millions[Tag == "GrossProfit"], "Quarterly gross profit"),
    COGS = single_value(
      Value_Millions[Tag %in% c("CostOfGoodsSold", "CostOfGoodsAndServicesSold")],
      "Quarterly COGS"
    ),
    .groups = "drop"
  ) %>%
  mutate(Revenue = COGS + Gross_Profit) %>%
  arrange(Year, Quarter)

assert_unique(UA_Quarterly_Income, c("Year", "Quarter"), "Quarterly income", 24L)

# 3. Calculate Q4 revenue and combine all 32 quarterly observations.
UA_Nine_Months <- UA_Quarterly_Income %>%
  group_by(Year) %>%
  summarise(Nine_Month_Revenue = sum(Revenue), .groups = "drop")

UA_Q4 <- UA_Financials %>%
  select(Year, Revenue_Original) %>%
  left_join(UA_Nine_Months, by = "Year") %>%
  transmute(Year, Quarter = "Q4", Revenue = Revenue_Original - Nine_Month_Revenue)

UA_Quarterly_Revenue_Complete <- bind_rows(
  UA_Quarterly_Income %>% select(Year, Quarter, Revenue),
  UA_Q4
) %>%
  arrange(Year, Quarter) %>%
  mutate(Period = paste(Year, Quarter),
         Source = if_else(Quarter == "Q4", "10-K", "10-Q"))

assert_unique(UA_Quarterly_Revenue_Complete, "Period", "Quarterly revenue", 32L)
stopifnot(!anyNA(UA_Quarterly_Revenue_Complete$Revenue),
          all(UA_Quarterly_Revenue_Complete$Revenue > 0))

# 4. Reconcile quarterly revenue to the original annual revenue totals.
revenue_reconciliation <- UA_Quarterly_Revenue_Complete %>%
  group_by(Year) %>%
  summarise(Quarterly_Total = sum(Revenue), .groups = "drop") %>%
  left_join(UA_Financials %>% select(Year, Revenue_Original), by = "Year") %>%
  mutate(Difference = Quarterly_Total - Revenue_Original)

stopifnot(all(abs(revenue_reconciliation$Difference) < 1e-6))

write.csv(
  UA_Quarterly_Revenue_Complete,
  "03_Cleaned_Data/UA_Quarterly_Revenue_2012_2019.csv",
  row.names = FALSE
)
message("Quarterly revenue dataset saved: ", nrow(UA_Quarterly_Revenue_Complete), " rows.")
