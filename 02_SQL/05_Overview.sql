-- Cyclistic | Compare trip volumes and duration distributions
-- SQL Server 2017+ | December 2025 through November 2026

-- Check the source. Each segment covers all 365 calendar days.
USE CyclisticLab;
GO
SELECT DB_NAME() AS database_name,
       segment,
       COUNT_BIG(*) AS rides,
       COUNT(DISTINCT ride_date) AS days_seen,
       MIN(ride_date) AS first_date,
       MAX(ride_date) AS last_date
FROM dbo.LabTrips
GROUP BY segment
ORDER BY segment;
GO

-- Calculate ride share within the full period.
;WITH totals AS (
    SELECT segment, COUNT_BIG(*) AS rides
    FROM dbo.LabTrips
    GROUP BY segment
)
SELECT segment, rides,
       SUM(rides) OVER () AS all_rides,
       CAST(100.0 * rides / SUM(rides) OVER ()
            AS decimal(6,2)) AS ride_share_pct
FROM totals
ORDER BY rides DESC;
GO

-- Compare mean and median duration in minutes.
SELECT DISTINCT segment,
       CAST(AVG(minutes) OVER (PARTITION BY segment)
            AS decimal(10,2)) AS mean_min,
       CAST(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY minutes)
            OVER (PARTITION BY segment)
            AS decimal(10,2)) AS median_min
FROM dbo.LabTrips
ORDER BY segment;
GO
