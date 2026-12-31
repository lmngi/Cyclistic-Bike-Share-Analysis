-- Cyclistic | Identify four-hour windows for a summer weekend pilot
-- SQL Server 2017+ | December 2025 through November 2026

USE CyclisticLab;
GO

-- Count casual departures across the system, including trips with missing station names.
-- Fill empty hours before applying a four-row frame. Windows end before midnight or at midnight.
WITH hours AS (
    SELECT h FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),
        (12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)) AS clock_hours(h)
), volumes AS (
    SELECT start_hour, COUNT_BIG(*) AS rides
    FROM dbo.LabTrips
    WHERE segment = 'casual' AND day_type = 'Weekend'
      AND ride_date >= '20260601' AND ride_date < '20260901'
    GROUP BY start_hour
), windows_4h AS (
    SELECT h,
           SUM(COALESCE(rides,0)) OVER (ORDER BY h ROWS BETWEEN CURRENT ROW AND 3 FOLLOWING) AS rides_4h,
           SUM(COALESCE(rides,0)) OVER () AS all_rides
    FROM hours LEFT JOIN volumes ON start_hour = h
)
SELECT h AS start_hour, h + 4 AS end_hour_exclusive, rides_4h, all_rides,
       CAST(100.0 * rides_4h / NULLIF(all_rides,0) AS decimal(6,2)) AS pct
FROM windows_4h
WHERE h <= 20
ORDER BY rides_4h DESC, h ASC;
GO

-- Count each trip with missing station information once, including trips missing both.
SELECT segment, COUNT_BIG(*) AS rides,
       COUNT_BIG(CASE WHEN origin IS NULL OR destination IS NULL THEN 1 END) AS missing_either,
       COUNT_BIG(CASE WHEN origin IS NULL AND destination IS NULL THEN 1 END) AS missing_both
FROM dbo.LabTrips
GROUP BY segment
ORDER BY segment;
GO
