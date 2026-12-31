# SQL Server workflow

SQL Server 2017+ on Windows with SSMS. The scripts target the project's December 2025 through November 2026 snapshot. Scripts 01–04 document the original setup and processing. If the cleaned table already exists, start with 05. Open each script in order in SSMS. Stop on errors.

| Script | Purpose |
| --- | --- |
| [01](01_Database_Setup.sql) | Create CyclisticLab and dbo.LabRaw if missing. |
| [02](02_Data_Import.sql) | Review @folder. Supply all 12 original monthly CSVs named YYYYMM-divvy-tripdata.csv. The default @last is 202611 for the full period. SQL Server needs read access to the files. The script checks expected counts before appending a month. |
| [03](03_Duration_Check.sql) | Compare duration rules before applying exclusions. |
| [04](04_Data_Cleaning.sql) | Run the batches sequentially in one session. Review exclusions before the transaction that creates dbo.LabTrips. The script refuses to overwrite that table. |
| [05](05_Overview.sql) | Compare volume, shares, averages and medians. |
| [06](06_Riding_Behavior.sql) | Examine hourly, daily, monthly and seasonal patterns. The fixed hourly denominators cover 261 weekdays and 104 weekend days. |
| [07](07_Stations_and_Bikes.sql) | Rank stations separately by endpoint and compare bike mix and duration. |
| [08](08_Campaign_Evidence.sql) | Find four-hour summer weekend windows and count missing endpoints. |

The first four scripts use dataset-specific assumptions. For a different snapshot, review filenames, expected row counts, date limits, calendar denominators and validation guards before use. The final four scripts read dbo.LabTrips. The database, source CSVs and local connection details are excluded from this package.
