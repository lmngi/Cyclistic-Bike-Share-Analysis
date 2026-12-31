# Data scope and fields

The project uses twelve monthly Divvy trip files for the Cyclistic case study. The analysis period uses local trip start dates from December 1, 2025 through November 30, 2026. Source files are kept separately.

| Field in dbo.LabTrips | Meaning |
| --- | --- |
| ride_id | Unique trip identifier after deduplication |
| source_month | Year and month of the input file |
| segment | Casual or member at the time of the trip |
| vehicle | Classic or electric bicycle |
| started_at, ended_at | Start and end timestamps |
| ride_date, month_start | Start date and first date of the start month |
| start_hour | Hour of departure from 0 to 23 |
| iso_day, day_type | Monday = 1 through Sunday = 7. Saturday and Sunday are weekend days. |
| season | Winter (Dec–Feb), spring (Mar–May), summer (Jun–Aug) or autumn (Sep–Nov) |
| origin, destination | Station names when present |
| origin_id, destination_id | Station identifiers when present |
| start_lat, start_lng, end_lat, end_lng | Geographic coordinates where supplied |
| duration_ms, minutes | Elapsed time in milliseconds and decimal minutes |

## Cleaning decisions

Each excluded row is assigned a single reason in priority order. The inputs total 6,386,317 records. Removing 35 duplicate copies, 12 out-of-period starts, 249 nonpositive durations, 159,032 positive trips under one minute and 5,043 remaining trips of at least 24 hours leaves 6,221,946 trips. Station names are optional.
