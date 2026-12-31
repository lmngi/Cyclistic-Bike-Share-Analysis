-- Cyclistic | Compare bike use and station traffic
-- SQL Server 2017+ | December 2025 through November 2026

USE CyclisticLab;
GO

-- Estimate bike shares within each segment.
;WITH bikes AS (
    SELECT segment, vehicle, COUNT_BIG(*) AS rides
    FROM dbo.LabTrips
    GROUP BY segment, vehicle
)
SELECT segment, vehicle, rides,
       SUM(rides) OVER (PARTITION BY segment) AS segment_rides,
       CAST(100.0 * rides / SUM(rides) OVER (PARTITION BY segment)
            AS decimal(6,2)) AS bike_share_pct
FROM bikes
ORDER BY segment, rides DESC;
GO

-- Compare durations by customer and bike type.
SELECT DISTINCT segment, vehicle,
       COUNT_BIG(*) OVER (PARTITION BY segment, vehicle) AS total_rides,
       CAST(AVG(minutes) OVER (PARTITION BY segment, vehicle)
            AS decimal(10,2)) AS avg_duration,
       CAST(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY minutes)
            OVER (PARTITION BY segment, vehicle) AS decimal(10,2)) AS median_duration
FROM dbo.LabTrips
ORDER BY segment, vehicle;
GO

-- Measure coverage for each station field separately.
SELECT segment, COUNT_BIG(*) AS rides,
       COUNT_BIG(origin) AS named_starts,
       COUNT_BIG(destination) AS named_ends,
       CAST(100.0 * COUNT_BIG(origin) / COUNT_BIG(*)
            AS decimal(6,2)) AS start_coverage_pct,
       CAST(100.0 * COUNT_BIG(destination) / COUNT_BIG(*)
            AS decimal(6,2)) AS end_coverage_pct
FROM dbo.LabTrips
GROUP BY segment
ORDER BY segment;
GO

-- Rank known starts and ends independently. Use alphabetical tie breaks.
;WITH volumes AS (
    SELECT segment, 'Start' AS station_role, origin AS station_name,
           COUNT_BIG(*) AS rides
    FROM dbo.LabTrips
    WHERE origin IS NOT NULL
    GROUP BY segment, origin
    UNION ALL
    SELECT segment, 'End' AS station_role, destination AS station_name,
           COUNT_BIG(*) AS rides
    FROM dbo.LabTrips
    WHERE destination IS NOT NULL
    GROUP BY segment, destination
), ranked AS (
    SELECT segment, station_role, station_name, rides,
           ROW_NUMBER() OVER (
               PARTITION BY segment, station_role
               ORDER BY rides DESC, station_name ASC
           ) AS station_rank
    FROM volumes
)
SELECT segment, station_role, station_rank, station_name, rides
FROM ranked
WHERE station_rank <= 10
ORDER BY segment, station_role, station_rank;
GO

-- Calculate the top-ten share of named trips for each direction.
;WITH volumes AS (
    SELECT segment, 'Start' AS station_role, origin AS station_name,
           COUNT_BIG(*) AS rides
    FROM dbo.LabTrips
    WHERE origin IS NOT NULL
    GROUP BY segment, origin
    UNION ALL
    SELECT segment, 'End' AS station_role, destination AS station_name,
           COUNT_BIG(*) AS rides
    FROM dbo.LabTrips
    WHERE destination IS NOT NULL
    GROUP BY segment, destination
), ranked AS (
    SELECT segment, station_role, station_name, rides,
           ROW_NUMBER() OVER (
               PARTITION BY segment, station_role
               ORDER BY rides DESC, station_name ASC
           ) AS station_rank
    FROM volumes
)
SELECT segment, station_role,
       SUM(CASE WHEN station_rank <= 10 THEN rides ELSE 0 END) AS top10_rides,
       SUM(rides) AS named_rides,
       CAST(100.0 * SUM(CASE WHEN station_rank <= 10 THEN rides ELSE 0 END)
            / NULLIF(SUM(rides),0) AS decimal(6,2)) AS top10_pct
FROM ranked
GROUP BY segment, station_role
ORDER BY segment, station_role;
GO

-- Examine summer weekend departure hours at Navy Pier.
SELECT start_hour,
       COUNT_BIG(*) AS total_rides,
       CAST(AVG(minutes) AS decimal(10,2)) AS avg_duration,
       CAST(100.0 * COUNT_BIG(*) / SUM(COUNT_BIG(*)) OVER ()
            AS decimal(6,2)) AS ride_share_pct
FROM dbo.LabTrips
WHERE segment = 'casual'
  AND day_type = 'Weekend'
  AND season = 'Summer'
  AND origin = N'Navy Pier'
GROUP BY start_hour
ORDER BY total_rides DESC, start_hour;
GO
