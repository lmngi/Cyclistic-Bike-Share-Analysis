-- Cyclistic | Create the project database and raw table
-- SQL Server 2017+ | December 2025 through November 2026

IF DB_ID(N'CyclisticLab') IS NULL
    EXEC(N'CREATE DATABASE CyclisticLab');
GO
USE CyclisticLab;
GO
IF DB_NAME() <> N'CyclisticLab' THROW 50000, 'Check database.', 1;
IF OBJECT_ID(N'dbo.LabRaw',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.LabRaw (
        source_month char(6) NOT NULL,
        ride_id varchar(64) COLLATE Latin1_General_100_BIN2 NULL,
        rideable_type varchar(50) NULL,
        started_at varchar(50) NULL, ended_at varchar(50) NULL,
        start_station_name nvarchar(255) NULL, start_station_id varchar(100) NULL,
        end_station_name nvarchar(255) NULL, end_station_id varchar(100) NULL,
        start_lat varchar(50) NULL, start_lng varchar(50) NULL,
        end_lat varchar(50) NULL, end_lng varchar(50) NULL,
        member_casual varchar(30) NULL
    );
END;
GO
