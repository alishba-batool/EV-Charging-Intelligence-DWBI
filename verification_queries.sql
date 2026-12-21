-- Purpose: Confirm ETL outputs and data-quality counts
USE EVChargingDW;

-- 1. Confirm all 13 tables exist
SHOW TABLES;

-- 2. Confirm all 5 stored procedures exist
SHOW PROCEDURE STATUS WHERE Db = 'EVChargingDW';

-- 3. Row counts - dimensions and facts
SELECT 'DimDate'                AS tbl, COUNT(*) AS n FROM DimDate
UNION ALL SELECT 'DimTime',                 COUNT(*) FROM DimTime
UNION ALL SELECT 'DimStation',              COUNT(*) FROM DimStation
UNION ALL SELECT 'DimCharger',              COUNT(*) FROM DimCharger
UNION ALL SELECT 'FactChargerAvailability', COUNT(*) FROM FactChargerAvailability
UNION ALL SELECT 'FactChargingSession',     COUNT(*) FROM FactChargingSession;

-- 4. Staging and staging rejects row counts
SELECT 'Stg_Session'                AS tbl, COUNT(*) AS n FROM Stg_Session
UNION ALL SELECT 'Stg_Station',             COUNT(*) FROM Stg_Station
UNION ALL SELECT 'Stg_Charger',             COUNT(*) FROM Stg_Charger
UNION ALL SELECT 'Stg_Tariff',              COUNT(*) FROM Stg_Tariff
UNION ALL SELECT 'Stg_Availability',        COUNT(*) FROM Stg_Availability
UNION ALL SELECT 'Staging_Rejects',         COUNT(*) FROM Staging_Rejects
UNION ALL SELECT 'Ref_PlantedDetail',       COUNT(*) FROM Ref_PlantedDetail;

-- 5. Stg_Session status breakdown
SELECT RowStatus, COUNT(*) AS n
FROM Stg_Session
GROUP BY RowStatus;

-- 6. Staging_Rejects breakdown by reject code (should be 273/273/272/272/272)
SELECT RejectCode, COUNT(*) AS n
FROM Staging_Rejects
GROUP BY RejectCode
ORDER BY RejectCode;

-- 7. Reject reasons detail
SELECT RejectCode, RejectReason, COUNT(*) AS RejectCount
FROM Staging_Rejects
GROUP BY RejectCode, RejectReason
ORDER BY RejectCode;

-- 8. Verify reporting views (row counts)
SELECT 'vw_SessionReport'          AS view_name, COUNT(*) AS n FROM vw_SessionReport
UNION ALL SELECT 'vw_AvailabilityReport', COUNT(*) FROM vw_AvailabilityReport
UNION ALL SELECT 'vw_RejectsReport',      COUNT(*) FROM vw_RejectsReport;

-- 9. Verify planted-error reconciliation (answer-key match)
SELECT
    (SELECT COUNT(*) FROM Staging_Rejects)       AS Detected,
    (SELECT COUNT(*) FROM Ref_PlantedDetail)     AS PlantedKey,
    CASE
        WHEN (SELECT COUNT(*) FROM Staging_Rejects) = 1362 THEN 'MATCH (1,362)'
        ELSE 'MISMATCH'
    END AS ReconciliationStatus;

-- 10. Sanity check - no NULL dim keys in facts
SELECT COUNT(*) AS NullChargerKeyRows  FROM FactChargingSession WHERE ChargerKey IS NULL;
SELECT COUNT(*) AS NullStationKeyRows  FROM FactChargingSession WHERE StationKey IS NULL;
SELECT COUNT(*) AS NullDateKeyRows     FROM FactChargingSession WHERE DateKey    IS NULL;
SELECT COUNT(*) AS NullTimeKeyRows     FROM FactChargingSession WHERE TimeKey    IS NULL;