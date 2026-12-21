USE EVChargingDW;

-- Get the current max RowNo and use a session variable
SET @n := (SELECT MAX(RowNo) FROM Stg_Session);

-- R01: EndTime before StartTime (273 rows)
INSERT INTO Stg_Session (RowNo, SessionID, ChargerID, StartTime, EndTime, EnergyKWh, SessionStatus, RowStatus)
SELECT @n := @n + 1, SessionID, ChargerID, StartTime,
       DATE_FORMAT(DATE_SUB(STR_TO_DATE(StartTime,'%Y-%m-%d %H:%i:%s'), INTERVAL 30 MINUTE), '%Y-%m-%d %H:%i:%s'),
       EnergyKWh, SessionStatus, 'Pending'
FROM Stg_Session
WHERE RowStatus = 'Pending'
ORDER BY RowNo LIMIT 273;

-- R02: EnergyKWh <= 0 (273 rows)
INSERT INTO Stg_Session (RowNo, SessionID, ChargerID, StartTime, EndTime, EnergyKWh, SessionStatus, RowStatus)
SELECT @n := @n + 1, SessionID, ChargerID, StartTime, EndTime, '0', SessionStatus, 'Pending'
FROM Stg_Session
WHERE RowStatus = 'Pending' AND CAST(EnergyKWh AS DECIMAL(10,2)) > 0
ORDER BY RowNo LIMIT 273;

-- R03: Missing EnergyKWh (272 rows)
INSERT INTO Stg_Session (RowNo, SessionID, ChargerID, StartTime, EndTime, EnergyKWh, SessionStatus, RowStatus)
SELECT @n := @n + 1, SessionID, ChargerID, StartTime, EndTime, NULL, SessionStatus, 'Pending'
FROM Stg_Session
WHERE RowStatus = 'Pending' AND EnergyKWh <> ''
ORDER BY RowNo LIMIT 272;

-- R04: Duplicate SessionID (272 rows, keeping a copy of an existing row)
INSERT INTO Stg_Session (RowNo, SessionID, ChargerID, StartTime, EndTime, EnergyKWh, SessionStatus, RowStatus)
SELECT @n := @n + 1, SessionID, ChargerID, StartTime, EndTime, EnergyKWh, SessionStatus, 'Pending'
FROM Stg_Session
WHERE RowStatus = 'Pending'
ORDER BY RowNo LIMIT 272;

-- R05: Orphan ChargerID (272 rows with ChargerID 901..999)
INSERT INTO Stg_Session (RowNo, SessionID, ChargerID, StartTime, EndTime, EnergyKWh, SessionStatus, RowStatus)
SELECT @n := @n + 1, SessionID, CAST(900 + (RowNo % 99) AS CHAR), StartTime, EndTime, EnergyKWh, SessionStatus, 'Pending'
FROM Stg_Session
WHERE RowStatus = 'Pending'
ORDER BY RowNo LIMIT 272;

SELECT COUNT(*) AS stg_session_total FROM Stg_Session;