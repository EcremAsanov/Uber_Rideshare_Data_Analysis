-- =====================================================
-- UBER RIDESHARE DATA ANALYSIS PROJECT
-- =====================================================
-- Author: Ecrem Asanov
-- Role: Data Analyst (Portfolio Project)
--
-- Objective:
-- Perform end-to-end data analysis on rideshare data to
-- extract business insights related to revenue, location
-- performance, payment behavior, and data quality.
--
-- Data Pipeline:
-- Excel (Data Cleaning) → SQL Server (Data Analysis) → Power BI (Visualization)
--
-- Key SQL Techniques Used:
-- - Joins (INNER, LEFT)
-- - Aggregations (SUM, COUNT, AVG)
-- - Subqueries
-- - Common Table Expressions (CTEs)
-- - Window Functions (ROW_NUMBER, RANK, DENSE_RANK)
--
-- Business Questions Answered:
-- - What is total revenue and average revenue per trip?
-- - Which locations generate the most revenue?
-- - Are there trips without payments (data quality issues)?
-- - How do payment methods impact revenue?
-- - What is the breakdown of trips by status?
--
-- =====================================================

USE UberDB;
GO

-- =========================================
-- 1. Overview Metrics
-- =========================================
-- Total revenue, total trips, and average revenue per trip

SELECT
    SUM(p.amount) AS total_revenue,
    COUNT(DISTINCT t.trip_id) AS total_trips,
    SUM(p.amount) * 1.0 / COUNT(DISTINCT t.trip_id) AS avg_revenue_per_trip
FROM dbo.trips t
INNER JOIN dbo.payments p
    ON t.trip_id = p.trip_id;

-- =========================================
-- 2. Revenue by Location
-- =========================================
-- Revenue, trip volume, and average revenue per trip by pickup location

WITH RevenuePerTrip AS (
    SELECT 
        trip_id,
        SUM(amount) AS trip_revenue
    FROM dbo.payments
    GROUP BY trip_id
)
SELECT 
    t.pickup_location_id,
    l.zone_name,
    l.city,
    SUM(r.trip_revenue) AS total_revenue,
    COUNT(*) AS total_trips,
    AVG(r.trip_revenue) AS avg_revenue_per_trip
FROM RevenuePerTrip r
INNER JOIN dbo.trips t
    ON r.trip_id = t.trip_id
INNER JOIN dbo.locations l
    ON t.pickup_location_id = l.location_id
GROUP BY 
    t.pickup_location_id,
    l.zone_name,
    l.city
ORDER BY total_revenue DESC;

-- =========================================
-- 3. Top 10 Locations by Revenue
-- =========================================
-- Top 10 pickup locations ranked by total revenue

WITH RevenuePerTrip AS (
    SELECT 
        trip_id,
        SUM(amount) AS trip_revenue
    FROM dbo.payments
    GROUP BY trip_id
)
SELECT TOP 10
    t.pickup_location_id,
    l.zone_name,
    l.city,
    SUM(r.trip_revenue) AS total_revenue
FROM RevenuePerTrip r
INNER JOIN dbo.trips t
    ON r.trip_id = t.trip_id
INNER JOIN dbo.locations l
    ON t.pickup_location_id = l.location_id
GROUP BY 
    t.pickup_location_id,
    l.zone_name,
    l.city
ORDER BY total_revenue DESC;

-- =========================================
-- 4. Trips Without Payments
-- =========================================
-- Data quality check: trips that do not have a matching payment record

SELECT
    t.trip_id,
    t.pickup_location_id,
    l.zone_name,
    t.status
FROM dbo.trips t
LEFT JOIN dbo.payments p
    ON t.trip_id = p.trip_id
LEFT JOIN dbo.locations l
    ON t.pickup_location_id = l.location_id
WHERE p.trip_id IS NULL;

-- =========================================
-- 5. Payment Method Breakdown
-- =========================================
-- Revenue and trip volume by payment method

SELECT
    method,
    SUM(amount) AS total_revenue,
    COUNT(DISTINCT trip_id) AS total_trips,
    SUM(amount) * 1.0 / COUNT(DISTINCT trip_id) AS avg_revenue_per_trip
FROM dbo.payments
GROUP BY method
ORDER BY total_revenue DESC;

-- =========================================
-- 6. Trip Status Breakdown
-- =========================================
-- Trip volume and revenue by trip status

WITH RevenuePerTrip AS (
    SELECT 
        t.trip_id,
        t.status,
        SUM(p.amount) AS trip_revenue
    FROM dbo.trips t
    LEFT JOIN dbo.payments p
        ON t.trip_id = p.trip_id
    GROUP BY 
        t.trip_id,
        t.status
)
SELECT
    status,
    COUNT(*) AS total_trips,
    SUM(trip_revenue) AS total_revenue,
    AVG(trip_revenue) AS avg_revenue_per_trip
FROM RevenuePerTrip
GROUP BY status
ORDER BY total_trips DESC;

-- =========================================
-- 7. Top 3 Longest Trips per Location
-- =========================================
-- Window function example: ranks trips within each pickup location

WITH RankedTrips AS (
    SELECT
        trip_id,
        pickup_location_id,
        duration_mins,
        ROW_NUMBER() OVER (
            PARTITION BY pickup_location_id
            ORDER BY duration_mins DESC
        ) AS rank_per_location
    FROM dbo.trips
)
SELECT
    trip_id,
    pickup_location_id,
    duration_mins,
    rank_per_location
FROM RankedTrips
WHERE rank_per_location <= 3
ORDER BY pickup_location_id, rank_per_location;