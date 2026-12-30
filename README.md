# Under Armour Financial Investigation (2012–2019)

**Author:** Epiphane Goussi  
**Tools:** R, Tableau, SEC EDGAR  
**Focus:** Financial statement analysis, earnings quality, working capital, competitor benchmarking, and investigative analytics.

## Project Overview

I investigated whether publicly available financial information could have revealed warning signs about the sustainability of Under Armour's revenue growth before its sharp deterioration in 2017.

The investigation combines historical financial statement analysis with a retrospective revenue scenario based on the SEC's 2021 findings. I distinguish evidence available by December 31, 2016, from information that became available afterward.

## Data Sources

- **[Under Armour SEC Filings](https://www.sec.gov/edgar/browse/?CIK=1336917&owner=exclude)** - Annual Form 10-K and quarterly Form 10-Q filings (2012-2019).
- **[SEC EDGAR API](https://www.sec.gov/search-filings/edgar-application-programming-interface)** - XBRL financial data extracted using R.
- **[Nike Annual Reports](https://investors.nike.com/company-information/annual-reports-proxy)** and **[Adidas Financial Publications](https://company.adidas.com/en/investors/financial-reports)** - Financial statements used for competitor benchmarking (2012-2019).
- **[SEC Administrative Order No. 33-10940](https://www.sec.gov/files/litigation/admin/2021/33-10940.pdf)** - May 3, 2021.Regulatory findings used for the retrospective revenue scenario analysis.

## Methodology

1. **Data Extraction:** Retrieved historical financial data from SEC ADGAR using R.
2. **Data Preparation:** Selected original financial filings,Standardized financial variables, validated observations, and reconciled quarterly revenue with annual totals.
3. **Financial Analysis:** Evalusted revenue growth, profitability, cash conversion, borrowing, and workingcapital indicators.
4. **Early Warning Analysis:** Examined annual and qurterly differences between accounts receivable, inventory, and revenue growth.
5. **Competitor Benchmarking:** Compare Under Armour with Nike and Adidas using financial indicators.
6. **Revenue Scenario Analysis:** Constructed a hypothetical revenue scenario based on the SEC's 2021 findings.
7. **Data Visualization:** Developed three Tableau dashboards to communicate the investigation findings.

## Key Findings

| Finding Inicator        | Key Finding                                                                                                                     |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| Revenue Growth          | Declined from 32.26% in 2014 to 3.13% in 2017.                                                                                  |
| Operating Margin        | Declined from 11.4% in 2014 to 0.56% in 2017.                                                                                   |
| Cash conversion         | In 2015, net income was $232.57 million, while operating cash flow was negative $44.10 million.                                 |
| Accounts Receivable     | Receivables growth exceeded revenue growth by 26.47 percentage points in 2015.                                                  |
| Inventory               | Inventory growth exceeded revenue growth by 17.40 percnetage points in 2015.                                                    |
| Quarterly Warning       | Receivables growth exceeded revenue growth for four consecutive quarters, from 2015 Q4 through 2016 Q3.                         |
| Competitor Benchmarking | Under Armour recorded a receivables growth gap of +26.47 pp in 2015, compared with −12.29 pp for Nike and −11.09 pp for Adidas. |

Collectively, these indicators provided reasonable grounds to question the sustainability of Under Armour's revenue growth before 2017, without independently establishing accounting misconduct.

## Tableau Dashboards

### Dashboard 1 - Financial Performance

![Financial Performance](./05_Tableau_Dashboards/Dashboards/Dashboard_01_Financial_Performance.png)

Examines revenue growth, profitability, cash conversion, borrowing, and free cash flow.

### Dashboard 2 - Early Warning Evidence

![Early Warning Evidence](05_Tableau_Dashboards/Dashboards/Dashboard_02_Early_Warning_Evidence.png)

Identifies working capital anomalies, persistent quarterly warning signals, and differences in competitor performance.

### Dashboard 3 - Revenue Scenario Analysis

![Revenue scenario Analysis](05_Tableau_Dashboards/Dashboards/Dashboard_03_Revenue_Scenario_Analysis.png)

Compares reported and hypothetical revenue growth using a retrospective scenario based on the SEC's 2021 findings.

[Download Tableau Package Workbook](./05_Tableau_Dashboards/Workbook/Under_Armour_Financial_Investigation.twbx)

## Repository Structure

| Folder                                          | Description                                                 |
| ----------------------------------------------- | ----------------------------------------------------------- | --- |
| [03_Cleaned_Data](03_Cleaned_Data/)             | Claened annual and quarterly financial datasets.            |
| [04_R_Code](04_R_Code/)                         | Seven documented and validated R scripts.                   |     |
| [04_Tableau_Data](04_Tableau_Data/)             | Five analytical datasets exported for Tableau.              |
| [05_Tableau_Dashboards](05_Tableau_Dashboards/) | Tableau workbook, dashboard images, and individual figures. |
| [07_Final_Report](07_Final_Report/)             | Complete financial investigation report in PDF format.      |

## Reproducing the Analysis

### Requirements

- R and RStuio or Posit Cloud
- R pachags: httr, jsonlite, and dplyr
- Internet access to retrieve SEC EDGAR data
- Tableau Desktop to open the packaged workbook

### Execution Order

1. 01_Data_Extraction.R
2. 02_Exploratory_Data_Analysis.R
3. 03_Quarterly_Data_extraction.R
4. 04_Quarterly_Analysis.R
5. 05_Competitor_Benchmarking.R
6. 06_SEC_Pull_Forward_Analysis.R
7. Tableau_Export.R

All seven scripts passed syntax validation and successfully execited in Posit Cloud. Key analytical results were verified against the final investigation report.

Detail setup and execution instructions are available in [RUN_INSTRUCTIONS.md](04_R_Code/RUN_INSTRUCTIONS.md).

The supplied CSV files preserve the data snapshot used in the investigation.

## Research Limitations

- The investigation relies on publicly available financial statement rather than internal transaction records.
- Differences in fiscal-year, accounting classifications, and business models limit direct competitor comparability.
- Working capital anomalies and weak cash conversion do not independently establish improper revenue recognition.
- The hypothetical revenue scenario depends on assumptions about the timing of pull-forward sales and does not represent a restatement of reported financial results.
- Retrospective findingd are didtinguished from evidence available by December 31, 2016.

## Conclusion

My investigation identified financial warning signals that were observable before 2017. Disproprtionate receivables growth, weak cash conversion, declining profitability, and divergence from competitors provided reasonable grounds to question the sustainability of Under Armour's revenue growth.

This project demonstrates my ability to extract and validate financial data, conduct investigative analysis in R, and communicate evidence-based findings through Tableau.

## Full Investigation Report

[Read the Full Financial Investigation Report (PDF)](07_Final_Report/Under_Armour_Financial_Investigation_Report.pdf)

The report includes the complete methology, financial analysis, supporting tables, figures, research limitations, references, and dashboard appendix.
