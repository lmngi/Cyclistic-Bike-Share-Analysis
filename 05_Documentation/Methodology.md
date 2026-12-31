# Cyclistic | Data and methodology

[Case study](Case_Study.md) · [Field definitions](../01_Data/Data_Dictionary.md) · [SQL run order](../02_SQL/README.md) · [DAX measures](../03_PowerBI/DAX_Measures.md)

## Source and scope

- **Source.** [Divvy system data](https://divvybikes.com/system-data), Chicago. The provider links to historical downloads and its data license. The portfolio reports aggregates from the project snapshot and omits the raw files.
- **Inputs.** Twelve monthly CSVs from `202512-divvy-tripdata.csv` through `202611-divvy-tripdata.csv`. The [import script](../02_SQL/02_Data_Import.sql) lists expected counts by file. The figures below describe this particular import.
- **Unit.** One retained `ride_id` per trip. The rider category applies at the time of the trip. The dataset has no stable person identifier for studying repeat use or membership purchases.
- **Dates.** The analysis uses recorded start times from December 1, 2025 inclusive to December 1, 2026 exclusive. The input filename identifies the source file. It does not determine the reporting month.

## Cleaning log

The [duration check](../02_SQL/03_Duration_Check.sql) precedes the [cleaning script](../02_SQL/04_Data_Cleaning.sql). SQL Server parses timestamps, trims station fields, converts empty strings to nulls and checks repeated trip IDs for conflicting values. Each discarded row receives one reason in the order below.

| Stage | Rows removed | Rows left |
| --- | ---: | ---: |
| Import into `dbo.LabRaw` | — | 6,386,317 |
| Invalid required fields or unsupported categories | 0 | 6,386,317 |
| Extra copies of repeated trip IDs | 35 | 6,386,282 |
| Start outside the reporting period | 12 | 6,386,270 |
| Zero or negative elapsed time | 249 | 6,386,021 |
| Positive elapsed time below 60 seconds | 159,032 | 6,226,989 |
| Elapsed time of 24 hours or more | 5,043 | 6,221,946 |
| **Total excluded and final rows in `dbo.LabTrips`** | **164,371** | **6,221,946** |

Retention was **97.43%**. The provider describes a short-trip filter on its system data page. The project import still contained sub-minute records, so the table reports the local validation counts. The duration thresholds are analysis choices and may exclude some genuine trips.

## Metric definitions

| Metric | Calculation | SQL |
| --- | --- | --- |
| Trip share | Trips for a customer type divided by trips for both types within the same period | [05](../02_SQL/05_Overview.sql) |
| Duration | Milliseconds between end and start divided by 60,000. Report mean and continuous 50th percentile by group. | [05](../02_SQL/05_Overview.sql) |
| Daily volume | Trip starts divided by calendar days in that group. Both customer types appear on every day of the full period. | [06](../02_SQL/06_Riding_Behavior.sql) |
| Weekend change | (Weekend daily average ÷ weekday daily average − 1) × 100. Calculate before rounding. | [06](../02_SQL/06_Riding_Behavior.sql) |
| E-bike share | Electric rides divided by all rides within the same customer type | [07](../02_SQL/07_Stations_and_Bikes.sql) |
| Station rank | Count named starts and named ends separately by customer type. Break equal counts alphabetically. | [07](../02_SQL/07_Stations_and_Bikes.sql) |
| Campaign window share | Casual departures in a four-hour period divided by all 374,003 casual summer weekend departures across the system | [08](../02_SQL/08_Campaign_Evidence.sql) |

A weekend means Saturday or Sunday. Summer means June through August. A window includes the start and excludes the end. The noon window covers starts at hours 12, 13, 14 and 15. Consecutive windows overlap, so their shares cannot be added.

## Reconciliation

| Group | Weekday starts (261 days) | Weekend starts (104 days) | Total trips |
| --- | ---: | ---: | ---: |
| Casual | 1,368,931 | 822,446 | 2,191,377 |
| Member | 3,076,494 | 954,075 | 4,030,569 |
| **Total** | **4,445,425** | **1,776,521** | **6,221,946** |

The [Power BI model](../04_Images/05_Data_Model.png) uses a one-to-many relationship from `DimDate[Date]` to `Trips[ride_date]`. The date check returned 365 calendar rows, 365 distinct dates in each table and zero unmatched trip dates. Ride Share removes filters on both `segment` and `Customer Type` in the denominator while retaining the date selection.

## Station coverage

| Customer type | Named starts | Named ends | Both names present |
| --- | ---: | ---: | ---: |
| Casual | 1,748,184 | 1,686,696 | 1,451,317 |
| Member | 3,251,833 | 3,268,483 | 2,763,998 |
| Total | 5,000,017 | 4,955,179 | 4,215,315 |

Across all trips, **2,006,631 (32.25%)** lacked at least one station name. A trip with only a named start contributes to the departure ranking. A trip with only a named end contributes to the arrival ranking. All retained trips contribute to the systemwide time analysis. Missing names could change which stations appear busiest.

## Rebuilding the analysis

Follow the [SQL instructions](../02_SQL/README.md) for the original snapshot. Scripts 01–04 cover database creation, ingestion, duration checks and cleaning. Scripts 05–08 read the prepared table. The setup and validation counts are specific to this dataset. For another period, revise the input inventory, date boundaries, denominators and count checks together.

The [dashboard export](../03_PowerBI/Cyclistic_Dashboard.pdf) provides a static view. The [measure reference](../03_PowerBI/DAX_Measures.md) and model diagram document the calculations and relationship. The campaign design in the case study is prospective. A conversion rate would require unique participants, assignment records and linked membership outcomes.
