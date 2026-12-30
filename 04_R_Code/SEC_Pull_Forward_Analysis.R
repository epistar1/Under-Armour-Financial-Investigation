# =============================================================================
# Under Armour Financial Investigation | Epiphane Goussi
# SEC_Pull_Forward_Analysis.R
#
# Purpose: Illustrate the potential effect of reallocating pull-forward sales
# identified in the SEC's 2021 findings on quarterly revenue growth.
# Inputs: UA_Quarterly_Revenue_Complete and pull-forward sales amounts
# recorded in the original research from SEC Administrative Order 33-10940.
# Output: UA_Revenue_Scenario (exported to Tableau by Tableau_Export.R).
# Run: After quarterly revenue extraction, in the same R session.
# Units: USD millions; growth rates in percent; differences in percentage points.
# Limitation: This is an illustrative scenario, not a financial restatement.
# =============================================================================

library(dplyr)

# 1. Record the pull-forward sales amounts used in the original scenario.
UA_Pull_Forward <- tibble(
  Year = c(2015, 2015, 2016, 2016, 2016, 2016),
  Quarter = c("Q3", "Q4", "Q1", "Q2", "Q3", "Q4"),
  Pull_Forward = c(45, 99, 17.5, 10, 65, 172)
)

assert_unique(UA_Pull_Forward, c("Year", "Quarter"), "Pull-forward amounts", 6L)
stopifnot(abs(sum(UA_Pull_Forward$Pull_Forward) - 408.5) < 1e-6)

# 2. Reallocate each pull-forward amount to the immediately following quarter.
# This timing is a modeling assumption, not a claim of actual shipment timing.
UA_Revenue_Scenario <- UA_Quarterly_Revenue_Complete %>%
  select(Year, Quarter, Period, Revenue) %>%
  left_join(UA_Pull_Forward, by = c("Year", "Quarter")) %>%
  arrange(Year, Quarter) %>%
  mutate(
    Pull_Forward = coalesce(Pull_Forward, 0),
    Reported_Revenue = Revenue,
    Restored_Revenue = lag(Pull_Forward, default = 0),
    Hypothetical_Revenue = Reported_Revenue - Pull_Forward + Restored_Revenue
  ) %>%
  mutate(
    Reported_Growth = (Reported_Revenue / lag(Reported_Revenue, 4) - 1) * 100,
    Hypothetical_Growth = (Hypothetical_Revenue / lag(Hypothetical_Revenue, 4) - 1) * 100,
    # Preserve the original Tableau field: reported minus hypothetical.
    Growth_Difference = Reported_Growth - Hypothetical_Growth
  )

# The report expresses change as hypothetical minus reported.
# Negate Growth_Difference for the report's Table 5 and dashboard commentary.
UA_Scenario_Report <- UA_Revenue_Scenario %>%
  select(Year, Quarter, Period, Reported_Growth, Hypothetical_Growth) %>%
  mutate(Difference = Hypothetical_Growth - Reported_Growth)

# 3. Verify that the scenario reallocates revenue without changing its total.
assert_unique(UA_Revenue_Scenario, "Period", "Revenue scenario", 32L)
stopifnot(
  !anyNA(UA_Revenue_Scenario$Hypothetical_Revenue),
  all(UA_Revenue_Scenario$Hypothetical_Revenue > 0),
  abs(sum(UA_Revenue_Scenario$Reported_Revenue) -
        sum(UA_Revenue_Scenario$Hypothetical_Revenue)) < 1e-6
)

message("Revenue scenario prepared: ", nrow(UA_Revenue_Scenario), " rows.")
