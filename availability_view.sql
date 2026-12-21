CREATE OR REPLACE VIEW vw_AvailabilityReport AS
SELECT
    a.ChargerKey,
    a.DateKey,
    d.FullDate,
    d.YearNum,
    d.MonthNum,
    d.MonthName,
    d.IsWeekend,
    c.ChargerID,
    c.ChargerType,
    c.PowerKW,
    c.Status AS ChargerStatus,
    a.AvailableMinutes,
    (1440 - a.AvailableMinutes) AS OutageMinutes,
    CASE WHEN a.AvailableMinutes = 0 THEN 1 ELSE 0 END AS IsFullOutage,
    CASE WHEN a.AvailableMinutes > 0 AND a.AvailableMinutes < 1440 THEN 1 ELSE 0 END AS IsPartialOutage
FROM FactChargerAvailability a
JOIN DimDate d    ON a.DateKey   = d.DateKey
JOIN DimCharger c ON a.ChargerKey = c.ChargerKey;

SELECT COUNT(*) AS avail_view_rows FROM vw_AvailabilityReport;