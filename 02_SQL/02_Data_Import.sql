-- Cyclistic | Import monthly CSV files and profile the raw data
-- SQL Server 2017+ | December 2025 through November 2026

USE CyclisticLab;
GO

-- Review @folder before use. The SQL Server service must be able to read this folder.
-- The default imports all 12 files. Use the original CSV files for this snapshot.
-- A row count match skips the month but does not establish identical file contents.
IF DB_NAME() <> N'CyclisticLab' THROW 50000, 'Check database.', 1;
SET NOCOUNT ON;
SET XACT_ABORT ON;
-- B. Only edit the two settings below.
DECLARE @folder nvarchar(1000) = N'C:\Cyclistic\raw\';
DECLARE @last char(6) = '202611';
DECLARE @files TABLE (ym char(6) PRIMARY KEY, expected int NOT NULL);
INSERT INTO @files VALUES
 ('202512',140534),('202601',137787),('202602',201450),('202603',317037),
 ('202604',448252),('202605',653704),('202606',762550),('202607',869051),
 ('202608',868191),('202609',770562),('202610',768705),('202611',448494);
IF NOT EXISTS(SELECT 1 FROM @files WHERE ym=@last) THROW 50001,'Invalid @last.',1;
IF EXISTS (SELECT source_month FROM dbo.LabRaw
           WHERE source_month NOT IN (SELECT ym FROM @files))
    THROW 50005,'Unexpected file month. Check the current lab database.',1;
DROP TABLE IF EXISTS #incoming;
SELECT TOP (0) ride_id, rideable_type, started_at, ended_at, start_station_name,
 start_station_id, end_station_name, end_station_id, start_lat,start_lng,end_lat,end_lng,
 member_casual INTO #incoming FROM dbo.LabRaw;
DECLARE @ym char(6), @expect int, @existing bigint, @cmd nvarchar(max);
WHILE EXISTS (SELECT 1 FROM @files WHERE ym<=@last)
BEGIN
    SELECT TOP (1) @ym=ym, @expect=expected FROM @files WHERE ym<=@last ORDER BY ym;
    SELECT @existing=COUNT_BIG(*) FROM dbo.LabRaw WHERE source_month=@ym;
    IF @existing NOT IN (0,@expect) THROW 50002,'Partial month. Inspect LabRaw before continuing.',1;
    IF @existing=0
    BEGIN
        TRUNCATE TABLE #incoming;
        -- Uploaded files are UTF-8, comma-separated with double quotes and Windows CRLF.
        SET @cmd = N'BULK INSERT #incoming FROM ''' +
            REPLACE(@folder+@ym+N'-divvy-tripdata.csv','''','''''')+
            N''' WITH (FORMAT=''CSV'', FIRSTROW=2, CODEPAGE=''65001'', TABLOCK);';
        PRINT @cmd;
        EXEC sys.sp_executesql @cmd;
        IF (SELECT COUNT_BIG(*) FROM #incoming)<>@expect
            THROW 50003,'Row count mismatch. Check source file, header and encoding.',1;
        IF EXISTS (SELECT 1 FROM #incoming WHERE member_casual IS NULL
                   OR member_casual NOT IN ('member','casual'))
            THROW 50004,'Check final field and line endings.',1;
        -- Source month is provenance. Assign calendar month later by started_at.
        INSERT INTO dbo.LabRaw SELECT @ym, i.* FROM #incoming AS i;
    END;
    DELETE FROM @files WHERE ym=@ym;
END;

-- C. Inventory. Group by the month in the source filename.
SELECT source_month, COUNT_BIG(*) AS raw_rows,
       MIN(CAST(x.t0 AS date)) AS first_start_date, MAX(CAST(x.t0 AS date)) AS last_start_date,
       MIN(LEN(ride_id)) AS shortest_id, MAX(LEN(ride_id)) AS longest_id,
       SUM(CASE WHEN source_month <> CONVERT(char(6),x.t0,112) THEN 1 ELSE 0 END) AS other_start_month
FROM dbo.LabRaw
CROSS APPLY (VALUES(TRY_CONVERT(datetime2(3),started_at,121))) x(t0)
WHERE source_month <= @last
GROUP BY source_month ORDER BY source_month;

-- D. Explore one out-of-month record. Compare source month with the actual start time.
SELECT TOP (5) source_month, ride_id, started_at, ended_at, member_casual
FROM dbo.LabRaw WHERE source_month='202512' ORDER BY started_at,ride_id;
IF @last='202512'
BEGIN
    PRINT 'Expected 140534 rows and 12 other_start_month. Now set @last to 202611 and rerun.';
    RETURN;
END;
IF (SELECT COUNT_BIG(*) FROM dbo.LabRaw)<>6386317 THROW 50006,'Check total rows.',1;
-- E. Volume and candidate key. Each ID identifies a trip.
SELECT COUNT_BIG(*) AS raw_rows, COUNT(DISTINCT source_month) AS file_months,
       COUNT(DISTINCT ride_id) AS unique_ids,
       SUM(CASE WHEN NULLIF(TRIM(ride_id),'') IS NULL THEN 1 ELSE 0 END) AS missing_ids
FROM dbo.LabRaw;

-- F. Repeated IDs: separate repeated keys, affected rows and excess copies.
DROP TABLE IF EXISTS #repeat_ids;
SELECT ride_id,COUNT_BIG(*) AS copies INTO #repeat_ids
FROM dbo.LabRaw WHERE ride_id IS NOT NULL GROUP BY ride_id HAVING COUNT_BIG(*)>1;
SELECT COUNT_BIG(*) AS repeated_ids, SUM(copies) AS affected_rows, SUM(copies-1) AS extra_rows
FROM #repeat_ids;
SELECT TOP (10) r.ride_id,r.source_month,r.started_at,r.ended_at,r.member_casual
FROM dbo.LabRaw r JOIN #repeat_ids d ON d.ride_id=r.ride_id
ORDER BY r.ride_id,r.source_month;
-- Check if copies differ on any of the 13 input fields. Exclude the assigned file month.
;WITH variants AS (
    SELECT DISTINCT r.ride_id,r.rideable_type,r.started_at,r.ended_at,r.start_station_name,
        r.start_station_id,r.end_station_name,r.end_station_id,r.start_lat,r.start_lng,
        r.end_lat,r.end_lng,r.member_casual
    FROM dbo.LabRaw r JOIN #repeat_ids d ON d.ride_id=r.ride_id
)
SELECT COUNT(*) AS conflicting_ids FROM
    (SELECT ride_id FROM variants GROUP BY ride_id HAVING COUNT_BIG(*)>1) AS conflicts;

-- G. Compare missing station names by segment and bike type.
SELECT member_casual,rideable_type,COUNT_BIG(*) AS raw_rows,
    SUM(CASE WHEN NULLIF(TRIM(start_station_name),'') IS NULL THEN 1 ELSE 0 END) AS missing_start,
    SUM(CASE WHEN NULLIF(TRIM(end_station_name),'') IS NULL THEN 1 ELSE 0 END) AS missing_end
FROM dbo.LabRaw GROUP BY member_casual,rideable_type ORDER BY member_casual,rideable_type;

-- H. Window, time quality and stations. We have not yet applied any filters.
-- One row can have several flags. Do not subtract the sum from raw_rows.
;WITH typed AS (
 SELECT source_month,TRY_CONVERT(datetime2(3),started_at,121) AS t0,
        TRY_CONVERT(datetime2(3),ended_at,121) AS t1,
        NULLIF(TRIM(start_station_name),'') AS origin,
        NULLIF(TRIM(end_station_name),'') AS destination
 FROM dbo.LabRaw
), timed AS (
 SELECT *,DATEDIFF_BIG(millisecond,t0,t1) AS ms FROM typed
)
SELECT
    COUNT(DISTINCT CASE WHEN t0>='20251201' AND t0<'20261201' THEN CAST(t0 AS date) END) AS days_in_window,
    SUM(CASE WHEN t0 IS NULL OR t1 IS NULL THEN 1 ELSE 0 END) AS bad_times,
    SUM(CASE WHEN source_month<>CONVERT(char(6),t0,112) THEN 1 ELSE 0 END) AS other_start_month,
    SUM(CASE WHEN t0<'20251201' OR t0>='20261201' THEN 1 ELSE 0 END) AS outside_window,
    SUM(CASE WHEN ms<=0 THEN 1 ELSE 0 END) AS nonpositive,
    SUM(CASE WHEN ms>0 AND ms<60000 THEN 1 ELSE 0 END) AS positive_under_minute,
    SUM(CASE WHEN ms>=86400000 THEN 1 ELSE 0 END) AS at_least_24h,
    SUM(CASE WHEN origin IS NULL THEN 1 ELSE 0 END) AS missing_start,
    SUM(CASE WHEN destination IS NULL THEN 1 ELSE 0 END) AS missing_end
FROM timed;
-- E: 6386317,12,6386282,0. F: 35,70,35 and 0 conflicts. G: 4 combinations.
-- H: 365,0,535,12,249,159032,5053,1305595,1371519.
