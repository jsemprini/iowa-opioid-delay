# CDC WONDER state-level mortality dataset

Data accompanying Jason Semprini’s *Delayed opioid settlement spending and overdose mortality in Iowa*, **Journal of Opioid Management**. [DOI: 10.5055/jom.1032](https://doi.org/10.5055/jom.1032).

## Coverage and sources

`final-cdc-wonder.csv` contains **1,326 state-year observations**: the 50 U.S. states and District of Columbia, annually from **1999–2024**. Each `fips`–`year` pair is unique. The file contains aggregate mortality statistics, not individual records.

Mortality data originate from CDC/NCHS death certificates accessed through [CDC WONDER](https://wonder.cdc.gov/). The paper describes final mortality data through 2023 and provisional data for 2024. See the [Multiple Cause of Death documentation](https://wonder.cdc.gov/wonder/help/mcd.html) and [Provisional Mortality documentation](https://wonder.cdc.gov/wonder/help/mcd-provisional.html). Provisional values may change in subsequent releases.

The study outcome is **unintentional drug-overdose mortality**, not an opioid-specific mortality measure. Original query exports, exact cause-code selections, extraction dates, and data-preparation code are not included in this repository.

## Variables

All mortality rates, rate confidence limits, and rate standard errors are expressed per **100,000 population**.

| Variable(s) | Description |
| --- | --- |
| `year` | Calendar year of death |
| `state` | State or District of Columbia name |
| `fips` | Numeric state FIPS code; leading zeros omitted |
| `population` | Population denominator |
| `count` | Unintentional overdose deaths |
| `crude` | Crude overdose mortality rate |
| `crude_lower`, `crude_upper`, `crude_se` | Crude rate’s 95% confidence limits and standard error |
| `adjustedrate` | Source age-adjusted overdose mortality rate |
| `aa_lower`, `aa_upper`, `aa_se` | Age-adjusted rate’s 95% confidence limits and standard error |
| `otherdeaths` | Other mortality death count, described in the paper as excluding overdose deaths |
| `othercrude`, `otheradjusted` | Crude and age-adjusted other-mortality rates |
| `adj_rate` | Analysis outcome; equals `adjustedrate` where that field is available |

**Missing values:** Empty cells indicate missing values. Thirteen early state-years have missing `adjustedrate` and associated uncertainty measures but populated `adj_rate` values. The method used to fill these values is not documented in the supplied analysis code. The file also contains death counts below 10, which CDC WONDER ordinarily suppresses; their derivation is not documented here. Treat this as a prepared study dataset rather than an unmodified WONDER export. Remove the trailing empty row when importing.

## Analysis files

`2-analysis-final.do` uses Stata 18 and merges mortality data with `long-ue.dta` by `year state`. The latter supplies annual state unemployment rates from the [Bureau of Labor Statistics](https://www.bls.gov/web/laus/laumstrk.htm), renamed from `rate` to `ue` in the code.

The analysis excludes DC, Louisiana, and Mississippi, retaining 48 states. Iowa is the treated state beginning in 2022. Data begin in 1999 to support lagged variables; the paper’s analysis period is 2000–2024. Update local file paths before running; external commands include `reghdfe`, `did_imputation`, and `sdid`.

Please cite both CDC/NCHS as the mortality data source and the accompanying paper when using this dataset.
