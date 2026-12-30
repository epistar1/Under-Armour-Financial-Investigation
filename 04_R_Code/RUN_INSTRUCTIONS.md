# Under Armour Financial Investigation — R scripts

**Author:** Epiphane Goussi

## Setup

Use a separate copy of the R project for validation. Preserve the original
CSV files and Tableau workbook used in the report. The scripts write relative
to the R project's working directory, not the directory containing an
individual script. The original script filenames (including the two filenames
with the spelling "Quartely") have been retained.

Required packages: httr, jsonlite, dplyr. Install only if needed:

```r
install.packages(c("httr", "jsonlite", "dplyr"))
```

Configure the SEC request contact information privately in the R session:

```r
Sys.setenv(SEC_USER_AGENT = "Your Name your-contact-email")
```

Replace the placeholder with your own name and contact email; do not commit
private contact details or .Renviron files. The data extraction scripts access
SEC EDGAR on demand; raw files are not required as local inputs.

## Run order

These scripts are designed to be sourced sequentially in one R session.
If located inside 04_R_Code, open the R project at its root and execute:

```r
scripts <- c(
  "01_Data_Extraction.R",
  "02_Exploratory_Data_Analysis.R",
  "03_Quartely_Data_Extraction.R",
  "04_Quartely_Analysis.R",
  "05_Competitor_Benchmarking.R",
  "SEC_Pull_Forward_Analysis.R",
  "Tableau_Export.R"
)

script_dir <- "04_R_Code"
# Use script_dir <- "." if the scripts are in the project root.

for (f in scripts) {
  parse(file = file.path(script_dir, f))
  message("Syntax PASS: ", f)
}

# Run only in a separate project copy, after configuring SEC_USER_AGENT.
for (f in scripts) {
  source(file.path(script_dir, f), encoding = "UTF-8")
}
```

## Expected outputs

| File | Expected rows |
|---|---:|
| 03_Cleaned_Data/UA_Financials_2012_2019.csv | 8 |
| 03_Cleaned_Data/UA_Quarterly_Revenue_2012_2019.csv | 32 |
| 03_Cleaned_Data/UA_Quarterly_Analysis_2012_2019.csv | 32 |
| 04_Tableau_Data/UA_Annual_Financials.csv | 8 |
| 04_Tableau_Data/UA_Annual_Analysis.csv | 8 |
| 04_Tableau_Data/Peer_Benchmark.csv | 24 |
| 04_Tableau_Data/UA_Revenue_Scenario.csv | 32 |
| 04_Tableau_Data/UA_Quarterly_Analysis.csv | 32 |

Compare the rebuilt files with the original report datasets before replacing
any original CSVs. The live SEC dataset can change; the scripts check for
conflicting facts and duplicate or missing keys rather than silently choosing
a value. Confirm the original manually recorded financial inputs against
their source filings.

## Methodological notes

- Monetary values are in USD millions except Adidas, whose monetary figures
  are in EUR millions. Compare ratios, not nominal currency amounts.
- Nike's fiscal year ends in May; the year-end periods are not identical to
  those of Under Armour and Adidas. Nike operating income is a calculated proxy.
- Quarterly revenue is reconstructed from gross profit and COGS in Q1–Q3;
  Q4 is annual revenue less the first three quarters. Operating cash flow is
  derived from cumulative cash-flow observations.
- The pull-forward model assumes amounts are restored to the next quarter.
  It is illustrative, not a restatement of actual financial results.
- The original Tableau field Growth_Difference is reported growth minus
  hypothetical growth. The report uses the opposite sign: hypothetical
  growth minus reported growth. UA_Scenario_Report contains the latter.
- Year-over-year growth in 2012 is missing because comparable 2011 data are
  outside the study period.
