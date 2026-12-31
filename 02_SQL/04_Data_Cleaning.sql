-- Cyclistic | Build the trip table in a single SSMS session
-- SQL Server 2017+ | December 2025 through November 2026

-- Check the source and destination before creating the cleaned table.
USE CyclisticLab;
GO
SELECT DB_NAME() AS active_database, @@SPID AS session_id,
       OBJECT_ID(N'dbo.LabTrips') AS existing_target;
SELECT COUNT_BIG(*) AS raw_rows, COUNT(DISTINCT ride_id) AS distinct_ids,
       COUNT(DISTINCT source_month) AS file_months,
       MIN(source_month) AS first_file, MAX(source_month) AS last_file
FROM dbo.LabRaw;
GO

-- Parse timestamps, coordinates and station names. Keep the source month.
IF DB_NAME() <> N'CyclisticLab' THROW 51001, N'Select CyclisticLab.', 1;
DROP TABLE IF EXISTS #P3Review;
DROP TABLE IF EXISTS #P3Dup;
DROP TABLE IF EXISTS #P3Typed;
SELECT source_month,
       NULLIF(TRIM(ride_id), '') AS ride_id,
       LOWER(NULLIF(TRIM(rideable_type), '')) AS vehicle,
       LOWER(NULLIF(TRIM(member_casual), '')) AS segment,
       TRY_CONVERT(datetime2(3), NULLIF(TRIM(started_at), ''), 121) AS started_at,
       TRY_CONVERT(datetime2(3), NULLIF(TRIM(ended_at), ''), 121) AS ended_at,
       NULLIF(TRIM(start_station_name), N'') AS origin,
       NULLIF(TRIM(start_station_id), '') AS origin_id,
       NULLIF(TRIM(end_station_name), N'') AS destination,
       NULLIF(TRIM(end_station_id), '') AS destination_id,
       TRY_CONVERT(decimal(18,15), NULLIF(TRIM(start_lat), '')) AS start_lat,
       TRY_CONVERT(decimal(18,15), NULLIF(TRIM(start_lng), '')) AS start_lng,
       TRY_CONVERT(decimal(18,15), NULLIF(TRIM(end_lat), '')) AS end_lat,
       TRY_CONVERT(decimal(18,15), NULLIF(TRIM(end_lng), '')) AS end_lng
INTO #P3Typed
FROM dbo.LabRaw;

SELECT COUNT_BIG(*) AS typed_rows,
       COUNT_BIG(*) - COUNT_BIG(ride_id) AS missing_id,
       COUNT_BIG(*) - COUNT_BIG(started_at) AS bad_start,
       COUNT_BIG(*) - COUNT_BIG(ended_at) AS bad_end
FROM #P3Typed;
SELECT TOP (5) source_month, ride_id, vehicle, segment, started_at, ended_at, origin
FROM #P3Typed ORDER BY started_at, ride_id;
GO

-- Compare all original fields of repeated IDs before choosing a record.
DROP TABLE IF EXISTS #P3Dup;
SELECT ride_id, COUNT_BIG(*) AS copies
INTO #P3Dup
FROM #P3Typed
WHERE ride_id IS NOT NULL
GROUP BY ride_id
HAVING COUNT_BIG(*) > 1;

SELECT COUNT_BIG(*) AS repeated_ids, SUM(copies) AS affected_rows,
       SUM(copies - 1) AS extra_copies
FROM #P3Dup;

;WITH variants AS (
    SELECT DISTINCT r.ride_id, r.rideable_type, r.started_at, r.ended_at,
           r.start_station_name, r.start_station_id, r.end_station_name, r.end_station_id,
           r.start_lat, r.start_lng, r.end_lat, r.end_lng, r.member_casual
    FROM dbo.LabRaw AS r
    INNER JOIN #P3Dup AS d ON r.ride_id = d.ride_id
)
SELECT ride_id, COUNT_BIG(*) AS versions
FROM variants
GROUP BY ride_id
HAVING COUNT_BIG(*) > 1;
GO

-- Rank duplicate records and assign one reason to each excluded row.
DROP TABLE IF EXISTS #P3Review;
;WITH ranked AS (
    SELECT t.*,
           DATEDIFF_BIG(MILLISECOND, started_at, ended_at) AS duration_ms,
           ROW_NUMBER() OVER (
               PARTITION BY ride_id
               ORDER BY CASE WHEN source_month = CONVERT(char(6), started_at, 112)
                             THEN 0 ELSE 1 END, source_month, started_at, ended_at
           ) AS rn
    FROM #P3Typed AS t
)
SELECT ranked.*,
       CASE
           WHEN ride_id IS NULL OR started_at IS NULL OR ended_at IS NULL
             OR segment IS NULL OR segment NOT IN ('casual', 'member')
             OR vehicle IS NULL OR vehicle NOT IN ('classic_bike', 'electric_bike')
               THEN '01_check_input'
           WHEN rn > 1 THEN '02_extra_copy'
           WHEN started_at < '20251201' OR started_at >= '20261201' THEN '03_outside_period'
           WHEN duration_ms <= 0 THEN '04_nonpositive'
           WHEN duration_ms < 60000 THEN '05_under_1_min'
           WHEN duration_ms >= 86400000 THEN '06_at_least_24h'
           ELSE '07_keep'
       END AS decision
INTO #P3Review
FROM ranked;

GO

-- Review retention counts and the exact duration boundaries.
SELECT decision, COUNT_BIG(*) AS row_count,
       SUM(CASE WHEN duration_ms >= 86400000 THEN 1 ELSE 0 END) AS also_at_least_24h
FROM #P3Review GROUP BY decision ORDER BY decision;
SELECT segment, COUNT_BIG(*) AS rides, COUNT(origin) AS named_starts,
       COUNT(destination) AS named_ends
FROM #P3Review WHERE decision = '07_keep'
GROUP BY segment ORDER BY segment;
SELECT v.ms, CASE WHEN v.ms >= 60000 AND v.ms < 86400000
                  THEN 'keep' ELSE 'exclude' END AS result
FROM (VALUES (59999), (60000), (86399999), (86400000)) AS v(ms)
ORDER BY v.ms;
GO

-- Create LabTrips once. Stop if the target already exists or counts differ.
SET XACT_ABORT ON;
IF DB_NAME() <> N'CyclisticLab' THROW 51010, N'Wrong database.', 1;
IF @@TRANCOUNT <> 0 THROW 51011, N'An open transaction exists.', 1;
IF OBJECT_ID(N'dbo.LabTrips') IS NOT NULL
    THROW 51012, N'LabTrips exists. Skip creation.', 1;
IF (SELECT COUNT_BIG(*) FROM #P3Review) <> 6386317
    THROW 51013, N'Unexpected raw row count.', 1;

IF EXISTS (
    SELECT e.label_code, e.expected_n
    FROM (VALUES ('02_extra_copy',35), ('03_outside_period',12), ('04_nonpositive',249),
                 ('05_under_1_min',159032), ('06_at_least_24h',5043), ('07_keep',6221946)
         ) AS e(label_code,expected_n)
    EXCEPT
    SELECT decision, COUNT_BIG(*) FROM #P3Review GROUP BY decision
) THROW 51014, N'Exclusion counts differ from the reference dataset.', 1;

IF EXISTS (
    SELECT v.ride_id FROM (
        SELECT DISTINCT r.ride_id, r.rideable_type, r.started_at, r.ended_at,
               r.start_station_name, r.start_station_id, r.end_station_name, r.end_station_id,
               r.start_lat, r.start_lng, r.end_lat, r.end_lng, r.member_casual
        FROM dbo.LabRaw AS r INNER JOIN #P3Dup AS d ON r.ride_id = d.ride_id
    ) AS v GROUP BY v.ride_id HAVING COUNT_BIG(*) > 1
) THROW 51015, N'Conflicting duplicate IDs.', 1;

BEGIN TRY
    BEGIN TRANSACTION;
    ;WITH kept AS (
        SELECT *,
               CAST(started_at AS date) AS ride_date,
               DATEFROMPARTS(YEAR(started_at), MONTH(started_at), 1) AS month_start,
               DATEPART(HOUR, started_at) AS start_hour,
               DATEDIFF(DAY, '19000101', started_at) % 7 + 1 AS iso_day
        FROM #P3Review
        WHERE decision = '07_keep'
    )
    SELECT source_month, ride_id, vehicle, segment, started_at, ended_at,
           origin, origin_id, destination, destination_id,
           start_lat, start_lng, end_lat, end_lng,
           duration_ms,
           CAST(duration_ms / 60000.0 AS decimal(12,6)) AS minutes,
           ride_date, month_start, start_hour, iso_day,
           CASE WHEN iso_day IN (6,7) THEN 'Weekend' ELSE 'Weekday' END AS day_type,
           CASE WHEN MONTH(ride_date) IN (12,1,2) THEN 'Winter'
                WHEN MONTH(ride_date) IN (3,4,5) THEN 'Spring'
                WHEN MONTH(ride_date) IN (6,7,8) THEN 'Summer'
                ELSE 'Autumn' END AS season
    INTO dbo.LabTrips
    FROM kept;

    CREATE UNIQUE NONCLUSTERED INDEX UX_LabTrips_ride_id ON dbo.LabTrips(ride_id);
    IF (SELECT COUNT_BIG(*) FROM dbo.LabTrips) <> 6221946
        THROW 51016, N'Unexpected clean row count.', 1;
    IF EXISTS (SELECT 1 FROM dbo.LabTrips
               WHERE ride_id IS NULL OR minutes IS NULL OR duration_ms IS NULL
                  OR duration_ms < 60000 OR duration_ms >= 86400000
                  OR ride_date IS NULL OR ride_date < '20251201' OR ride_date >= '20261201')
        THROW 51017, N'Clean data violates the inclusion rules.', 1;
    COMMIT TRANSACTION;
    PRINT N'LabTrips created.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- Check trip IDs, dates, durations and coverage.
USE CyclisticLab;
GO
SELECT COUNT_BIG(*) AS raw_rows FROM dbo.LabRaw;
SELECT COUNT_BIG(*) AS clean_rows, COUNT(DISTINCT ride_id) AS unique_ids,
       COUNT(DISTINCT ride_date) AS days_in_scope,
       COUNT(DISTINCT month_start) AS months_in_scope,
       MIN(ride_date) AS first_date, MAX(ride_date) AS last_date,
       SUM(CASE WHEN duration_ms IS NULL OR duration_ms < 60000
                      OR duration_ms >= 86400000 OR minutes IS NULL OR minutes < 1 OR minutes >= 1440
                      OR ride_date IS NULL OR ride_date < '20251201' OR ride_date >= '20261201'
                      OR iso_day NOT BETWEEN 1 AND 7 OR start_hour NOT BETWEEN 0 AND 23
                THEN 1 ELSE 0 END) AS violations
FROM dbo.LabTrips;
SELECT TOP (5) ride_id, segment, vehicle, started_at, ended_at, minutes,
       ride_date, month_start, iso_day, day_type, start_hour, season
FROM dbo.LabTrips ORDER BY started_at, ride_id;
GO

-- Compare station coverage by customer type.
USE CyclisticLab;
GO
SELECT segment, COUNT_BIG(*) AS rides,
       COUNT_BIG(*) - COUNT_BIG(origin) AS unnamed_starts,
       COUNT_BIG(*) - COUNT_BIG(destination) AS unnamed_ends,
       CAST(AVG(minutes) AS decimal(10,2)) AS mean_minutes
FROM dbo.LabTrips GROUP BY segment ORDER BY segment;

SELECT segment, day_type, COUNT_BIG(*) AS rides, COUNT(DISTINCT ride_date) AS days_seen
FROM dbo.LabTrips GROUP BY segment, day_type ORDER BY segment, day_type;

GO
