USE EVChargingDW;

CREATE OR REPLACE VIEW vw_SessionReport AS
SELECT
    f.SessionID,
    d.DateKey,
    d.FullDate,
    d.YearNum,
    d.MonthNum,
    d.MonthName,
    d.DayName,
    d.DayOfWeekNum,
    d.IsWeekend,
    t.TimeKey,
    t.HourOfDay,
    t.HourLabel,
    t.TimeBand,
    s.StationID,
    s.StationName,
    s.City,
    s.Area,
    c.ChargerID,
    c.ChargerType,
    c.PowerKW,
    f.StartTime,
    f.EndTime,
    f.DurationMinutes,
    f.EnergyKWh,
    f.SessionStatus,
    f.RatePerKWh,
    f.EstimatedAmount
FROM FactChargingSession f
JOIN DimDate d    ON f.DateKey   = d.DateKey
JOIN DimTime t    ON f.TimeKey   = t.TimeKey
JOIN DimCharger c ON f.ChargerKey = c.ChargerKey
JOIN DimStation s ON f.StationKey = s.StationKey;

-- Quick check:
SELECT COUNT(*) AS view_rows FROM vw_SessionReport;