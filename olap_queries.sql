USE EVChargingDW;

SELECT
    d.YearNum,
    d.MonthNum,
    d.MonthName,
    COUNT(*) AS TotalSessions,
    SUM(f.EnergyKWh) AS TotalEnergyKWh,
    ROUND(SUM(f.EstimatedAmount), 2) AS TotalRevenuePKR,
    ROUND(AVG(f.DurationMinutes), 1) AS AvgDurationMin
FROM FactChargingSession f
JOIN DimDate d ON f.DateKey = d.DateKey
GROUP BY d.YearNum, d.MonthNum, d.MonthName WITH ROLLUP;

SELECT
    t.TimeBand,
    COUNT(*) AS Sessions,
    ROUND(SUM(f.EnergyKWh), 2) AS EnergyKWh,
    ROUND(AVG(f.DurationMinutes), 1) AS AvgDuration
FROM FactChargingSession f
JOIN DimTime t ON f.TimeKey = t.TimeKey
GROUP BY t.TimeBand WITH ROLLUP;

SELECT
    d.YearNum,
    d.QuarterNum,
    d.MonthNum,
    d.MonthName,
    d.DayOfWeekNum,
    d.DayName,
    COUNT(*) AS Sessions,
    ROUND(SUM(f.EnergyKWh), 2) AS Energy
FROM FactChargingSession f
JOIN DimDate d ON f.DateKey = d.DateKey
GROUP BY d.YearNum, d.QuarterNum, d.MonthNum, d.MonthName, d.DayOfWeekNum, d.DayName
ORDER BY d.YearNum, d.QuarterNum, d.MonthNum, d.DayOfWeekNum;

SELECT
    d.FullDate,
    d.DayName,
    t.HourOfDay,
    COUNT(*) AS Sessions,
    ROUND(SUM(f.EnergyKWh), 2) AS Energy
FROM FactChargingSession f
JOIN DimDate d ON f.DateKey = d.DateKey
JOIN DimTime t ON f.TimeKey = t.TimeKey
WHERE d.FullDate = '2026-06-15'
GROUP BY d.FullDate, d.DayName, t.HourOfDay
ORDER BY t.HourOfDay;

SELECT
    s.City,
    c.ChargerType,
    COUNT(*) AS Sessions,
    ROUND(SUM(f.EnergyKWh), 2) AS EnergyKWh,
    ROUND(SUM(f.EstimatedAmount), 2) AS RevenuePKR
FROM FactChargingSession f
JOIN DimCharger c ON f.ChargerKey = c.ChargerKey
JOIN DimStation s ON f.StationKey = s.StationKey
WHERE s.City = 'Islamabad'
GROUP BY s.City, c.ChargerType;

SELECT
    c.ChargerType,
    COUNT(*) AS Sessions,
    ROUND(AVG(f.DurationMinutes), 1) AS AvgDurationMin,
    ROUND(AVG(f.EnergyKWh), 2) AS AvgEnergyKWh
FROM FactChargingSession f
JOIN DimCharger c ON f.ChargerKey = c.ChargerKey
WHERE c.ChargerType = 'DC'
GROUP BY c.ChargerType;

SELECT
    s.City,
    c.ChargerType,
    d.YearNum,
    d.QuarterNum,
    COUNT(*) AS Sessions,
    ROUND(SUM(f.EnergyKWh), 2) AS Energy
FROM FactChargingSession f
JOIN DimCharger c ON f.ChargerKey = c.ChargerKey
JOIN DimStation s ON f.StationKey = s.StationKey
JOIN DimDate d ON f.DateKey = d.DateKey
WHERE s.City = 'Rawalpindi'
  AND c.ChargerType = 'DC'
  AND d.YearNum = 2026
  AND d.QuarterNum = 1
GROUP BY s.City, c.ChargerType, d.YearNum, d.QuarterNum;

SELECT
    d.IsWeekend,
    t.TimeBand,
    f.SessionStatus,
    COUNT(*) AS Sessions,
    ROUND(SUM(f.EnergyKWh), 2) AS Energy
FROM FactChargingSession f
JOIN DimDate d ON f.DateKey = d.DateKey
JOIN DimTime t ON f.TimeKey = t.TimeKey
WHERE t.TimeBand = 'Evening Peak'
  AND f.SessionStatus = 'Completed'
  AND d.IsWeekend = 1
GROUP BY d.IsWeekend, t.TimeBand, f.SessionStatus;

SELECT
    t.TimeBand,
    SUM(CASE WHEN c.ChargerType = 'AC' THEN 1 ELSE 0 END) AS AC_Sessions,
    SUM(CASE WHEN c.ChargerType = 'DC' THEN 1 ELSE 0 END) AS DC_Sessions,
    COUNT(*) AS Total_Sessions
FROM FactChargingSession f
JOIN DimTime t ON f.TimeKey = t.TimeKey
JOIN DimCharger c ON f.ChargerKey = c.ChargerKey
GROUP BY t.TimeBand
ORDER BY FIELD(t.TimeBand, 'Off-Peak', 'Shoulder', 'Evening Peak');

SELECT
    d.YearNum,
    d.MonthNum,
    d.MonthName,
    ROUND(SUM(CASE WHEN c.ChargerType = 'AC' THEN f.EstimatedAmount ELSE 0 END), 2) AS AC_RevenuePKR,
    ROUND(SUM(CASE WHEN c.ChargerType = 'DC' THEN f.EstimatedAmount ELSE 0 END), 2) AS DC_RevenuePKR,
    ROUND(SUM(f.EstimatedAmount), 2) AS Total_RevenuePKR
FROM FactChargingSession f
JOIN DimDate d ON f.DateKey = d.DateKey
JOIN DimCharger c ON f.ChargerKey = c.ChargerKey
GROUP BY d.YearNum, d.MonthNum, d.MonthName
ORDER BY d.YearNum, d.MonthNum;

SELECT
    c.ChargerType,
    c.Status AS ChargerStatus,
    COUNT(*) AS ChargerDays,
    ROUND(AVG(a.AvailableMinutes), 1) AS AvgAvailableMin,
    ROUND(100.0 * SUM(a.AvailableMinutes) / (COUNT(*) * 1440), 2) AS AvailabilityPct
FROM FactChargerAvailability a
JOIN DimCharger c ON a.ChargerKey = c.ChargerKey
GROUP BY c.ChargerType, c.Status WITH ROLLUP;