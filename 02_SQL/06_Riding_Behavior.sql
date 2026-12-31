-- Cyclistic | Explore calendar patterns in trip starts
-- SQL Server 2017+ | December 2025 through November 2026

USE CyclisticLab;
GO

-- This reporting period includes 261 weekdays and 104 weekend days.
-- Daily rides by weekday. Monday = 1 and Sunday = 7.
SELECT segment, iso_day,
       COUNT_BIG(*) AS rides,
       COUNT(DISTINCT ride_date) AS days_seen,
       CAST(1.0 * COUNT_BIG(*) / COUNT(DISTINCT ride_date)
            AS decimal(12,2)) AS rides_per_day
FROM dbo.LabTrips
GROUP BY segment, iso_day
ORDER BY segment, iso_day;
GO

-- Compare daily averages using weekdays as the baseline.
;WITH daily AS (
    SELECT segment, day_type, ride_date, COUNT_BIG(*) AS rides
    FROM dbo.LabTrips
    GROUP BY segment, day_type, ride_date
), rates AS (
    SELECT segment,
           AVG(CASE WHEN day_type = 'Weekday' THEN 1.0 * rides END) AS wd,
           AVG(CASE WHEN day_type = 'Weekend' THEN 1.0 * rides END) AS we
    FROM daily
    GROUP BY segment
)
SELECT segment,
       CAST(wd AS decimal(12,2)) AS weekday_avg,
       CAST(we AS decimal(12,2)) AS weekend_avg,
       CAST(100.0 * (we - wd) / NULLIF(wd, 0)
            AS decimal(8,2)) AS weekend_change_pct
FROM rates
ORDER BY segment;
GO

-- Rank hours within each segment and day type.
;WITH hourly AS (
    SELECT segment, day_type, start_hour, COUNT_BIG(*) AS rides
    FROM dbo.LabTrips
    GROUP BY segment, day_type, start_hour
)
SELECT segment, day_type, start_hour, rides,
       CAST(1.0 * rides / CASE WHEN day_type = 'Weekend' THEN 104 ELSE 261 END
            AS decimal(12,2)) AS rides_per_day_at_hour,
       RANK() OVER (
           PARTITION BY segment, day_type
           ORDER BY rides DESC
       ) AS hour_rank
FROM hourly
ORDER BY segment, day_type, hour_rank, start_hour;
GO

-- Aggregate by trip start month.
SELECT segment, month_start,
       COUNT_BIG(*) AS rides,
       COUNT(DISTINCT ride_date) AS days_seen,
       CAST(1.0 * COUNT_BIG(*) / COUNT(DISTINCT ride_date)
            AS decimal(12,2)) AS rides_per_day
FROM dbo.LabTrips
GROUP BY segment, month_start
ORDER BY segment, month_start;
GO

-- Compare season totals, shares and daily averages.
SELECT segment, season, COUNT_BIG(*) AS total_rides,
       COUNT(DISTINCT ride_date) AS total_days,
       CAST(1.0 * COUNT_BIG(*) / COUNT(DISTINCT ride_date) AS decimal(12,2)) AS avg_daily_rides,
       CAST(AVG(minutes) AS decimal(10,2)) AS avg_duration,
       CAST(100.0 * COUNT_BIG(*) / SUM(COUNT_BIG(*)) OVER (PARTITION BY segment)
            AS decimal(6,2)) AS seasonal_share_pct
FROM dbo.LabTrips
GROUP BY segment, season
ORDER BY segment, total_rides DESC;
GO
