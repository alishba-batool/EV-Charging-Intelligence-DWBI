-- =====================================================================
-- EV Charging Intelligence | Member A | Step 2: Source database DDL
-- DBMS: MySQL 8.0+ (run in MySQL Workbench)      DATA IS SYNTHETIC
-- Contract tables (Step 0): Station, Charger, ChargingSession, Tariff,
--                           ChargerAvailability
-- =====================================================================
DROP DATABASE IF EXISTS EVChargingSource;
CREATE DATABASE EVChargingSource CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE EVChargingSource;

-- ---------------------------------------------------------------------
CREATE TABLE Station (
    StationID    INT           NOT NULL,
    StationName  VARCHAR(100)  NOT NULL,
    City         VARCHAR(50)   NOT NULL,
    Area         VARCHAR(50)   NOT NULL,
    Address      VARCHAR(150)  NOT NULL,
    CONSTRAINT PK_Station PRIMARY KEY (StationID),
    CONSTRAINT UQ_Station_Name UNIQUE (StationName)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
CREATE TABLE Charger (
    ChargerID    INT           NOT NULL,
    StationID    INT           NOT NULL,
    ChargerType  VARCHAR(2)    NOT NULL,          -- AC or DC
    PowerKW      DECIMAL(5,1)  NOT NULL,          -- 7.0 / 30.0 / 45.0 / 60.0
    Status       VARCHAR(20)   NOT NULL,          -- Active / Maintenance
    CONSTRAINT PK_Charger PRIMARY KEY (ChargerID),
    CONSTRAINT FK_Charger_Station FOREIGN KEY (StationID) REFERENCES Station (StationID),
    CONSTRAINT CK_Charger_Type   CHECK (ChargerType IN ('AC','DC')),
    CONSTRAINT CK_Charger_Power  CHECK (PowerKW > 0),
    CONSTRAINT CK_Charger_Status CHECK (Status IN ('Active','Maintenance','Offline'))
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- NOTE: deliberately NO CHECK on EndTime > StartTime or EnergyKWh > 0.
-- Those are *business rules* (reject codes R01/R02) enforced in the ETL,
-- not by the source DB. Keys + NOT NULL still catch R03/R04/R05 here.
CREATE TABLE ChargingSession (
    SessionID      INT           NOT NULL,
    ChargerID      INT           NOT NULL,
    StartTime      DATETIME      NOT NULL,
    EndTime        DATETIME      NOT NULL,
    EnergyKWh      DECIMAL(8,2)  NOT NULL,
    SessionStatus  VARCHAR(20)   NOT NULL,        -- Completed / Interrupted / Failed
    CONSTRAINT PK_ChargingSession PRIMARY KEY (SessionID),
    CONSTRAINT FK_Session_Charger FOREIGN KEY (ChargerID) REFERENCES Charger (ChargerID),
    CONSTRAINT CK_Session_Status  CHECK (SessionStatus IN ('Completed','Interrupted','Failed'))
) ENGINE=InnoDB;

CREATE INDEX IX_Session_Start   ON ChargingSession (StartTime);
CREATE INDEX IX_Session_Charger ON ChargingSession (ChargerID, StartTime);

-- ---------------------------------------------------------------------
CREATE TABLE Tariff (
    TariffID       INT           NOT NULL,
    ChargerType    VARCHAR(2)    NOT NULL,
    RatePerKWh     DECIMAL(8,2)  NOT NULL,        -- PKR per kWh
    EffectiveFrom  DATE          NOT NULL,
    CONSTRAINT PK_Tariff PRIMARY KEY (TariffID),
    CONSTRAINT UQ_Tariff UNIQUE (ChargerType, EffectiveFrom),
    CONSTRAINT CK_Tariff_Type CHECK (ChargerType IN ('AC','DC')),
    CONSTRAINT CK_Tariff_Rate CHECK (RatePerKWh > 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
CREATE TABLE ChargerAvailability (
    ChargerID         INT       NOT NULL,
    AvailDate         DATE      NOT NULL,
    AvailableMinutes  SMALLINT  NOT NULL,         -- 0..1440
    CONSTRAINT PK_ChargerAvailability PRIMARY KEY (ChargerID, AvailDate),
    CONSTRAINT FK_Avail_Charger FOREIGN KEY (ChargerID) REFERENCES Charger (ChargerID),
    CONSTRAINT CK_Avail_Minutes CHECK (AvailableMinutes BETWEEN 0 AND 1440)
) ENGINE=InnoDB;

-- Done. Verify:
SHOW TABLES;
