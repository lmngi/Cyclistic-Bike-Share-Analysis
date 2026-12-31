-- Cyclistic | Compare duration policies on the raw trips
-- SQL Server 2017+ | December 2025 through November 2026

USE CyclisticLab;
GO

-- Compare mean duration under three inclusion rules.
;WITH durations AS (
    SELECT rideable_type,
           DATEDIFF_BIG(MILLISECOND,
               TRY_CONVERT(datetime2(3), started_at, 121),
               TRY_CONVERT(datetime2(3), ended_at, 121)) AS ms
    FROM dbo.LabRaw
)
SELECT rideable_type,
       COUNT_BIG(*) AS raw_rows,
       CAST(AVG(ms / 60000.0) AS decimal(10,2)) AS raw_mean_min,
       CAST(AVG(CASE WHEN ms > 0 THEN ms / 60000.0 END)
            AS decimal(10,2)) AS positive_mean_min,
       CAST(AVG(CASE WHEN ms >= 60000 AND ms < 86400000 THEN ms / 60000.0 END)
            AS decimal(10,2)) AS filtered_mean_min
FROM durations
GROUP BY rideable_type
ORDER BY rideable_type;

-- Assign the first matching exclusion reason to avoid double counting.
;WITH typed AS (
    SELECT source_month, ride_id, member_casual,
           TRY_CONVERT(datetime2(3), started_at, 121) AS t0,
           TRY_CONVERT(datetime2(3), ended_at, 121) AS t1
    FROM dbo.LabRaw
), numbered AS (
    SELECT *,
           DATEDIFF_BIG(MILLISECOND, t0, t1) AS ms,
           ROW_NUMBER() OVER (
               PARTITION BY ride_id
               ORDER BY CASE WHEN source_month = CONVERT(char(6), t0, 112)
                             THEN 0 ELSE 1 END, source_month, t0, t1
           ) AS rn
    FROM typed
), reviewed AS (
    SELECT ms,
           CASE
               WHEN NULLIF(TRIM(ride_id),'') IS NULL OR t0 IS NULL OR t1 IS NULL
                 OR member_casual IS NULL OR member_casual NOT IN ('member','casual')
                 THEN '01_check_input'
               WHEN rn > 1 THEN '02_extra_copy'
               WHEN t0 < '20251201' OR t0 >= '20261201' THEN '03_outside_period'
               WHEN ms <= 0 THEN '04_nonpositive'
               WHEN ms < 60000 THEN '05_under_1_min'
               WHEN ms >= 86400000 THEN '06_at_least_24h'
               ELSE '07_keep'
           END AS decision
    FROM numbered
)
SELECT decision, COUNT_BIG(*) AS row_count,
       SUM(CASE WHEN ms >= 86400000 THEN 1 ELSE 0 END) AS also_at_least_24h
FROM reviewed
GROUP BY decision
ORDER BY decision;
