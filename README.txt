# EV Charging Intelligence — DWBI Lab Project

A complete **Data Warehousing and Business Intelligence** project that builds an end-to-end pipeline for a fictional electric-vehicle (EV) charging network of **14 stations and 50 chargers** across Islamabad and Rawalpindi. Data is 100% synthetic; no real charging network, vehicle, or customer is represented.

## 🎯 What the Project Does

Operational EV charging records are collected in a constrained relational source database, validated and cleansed through an ETL pipeline that detects five reject rules, loaded into a star-schema data warehouse, and presented to management through an interactive 5-page Power BI dashboard.

**Final warehouse holds:** 34,062 charging sessions · 18,250 charger-day availability rows · 629,962.78 kWh energy delivered · PKR 44.42 million estimated revenue · 99.27% charger availability · 1,362 planted errors detected with 100% match.

## 👥 Team & Responsibilities

| Member | Part | What They Did |
| :--- | :--- | :--- |
| **Khansa** | Part A — Source Database & Synthetic Data | Designed the 14-station / 50-charger network; built the source DDL (`EVChargingSource` with 5 tables: Station, Charger, ChargingSession, Tariff, ChargerAvailability); wrote the Python (`pandas`/`numpy`) seeded generator that produced one year of realistic synthetic data; created the separate dirty file with 1,362 planted errors (R01–R05); validated source data and ran schema constraint tests. |
| **Zainab** | Part B — Staging, Data Warehouse & ETL | Designed the star-schema data warehouse (`EVChargingDW`): 4 dimensions (`DimDate`, `DimTime`, `DimStation`, `DimCharger`) + 2 facts (`FactChargingSession`, `FactChargerAvailability`); created unconstrained staging tables (`Stg_*`); wrote 5 stored procedures (`sp_LoadStagingReference`, `sp_ValidateSessions`, `sp_LoadDimensions`, `sp_LoadFact`, `sp_RunETL`) that validate R01–R05, log every rejected row to `Staging_Rejects`, and load dimensions/facts. |
| **Alishba** | Part C — ETL Execution & Power BI Dashboard | Executed the full ETL in MySQL Workbench (loaded 34,062 clean + 1,362 dirty rows into staging, ran `sp_RunETL()`); created 3 flat reporting views (`vw_SessionReport`, `vw_AvailabilityReport`, `vw_RejectsReport`); connected Power BI Desktop via MySQL Connector/NET; wrote 20+ DAX measures; designed the 5-page interactive dashboard and verified every KPI against the planted-error answer key. |

## 🏗️ Architecture

```text
Python generator
├── clean → EVChargingSource (5 constrained tables)
└── dirty → Staging (Stg_Session, 35,424 rows)
      ↓
sp_RunETL()
├── sp_LoadStagingReference
├── sp_ValidateSessions → Staging_Rejects (1,362 rows)
├── sp_LoadDimensions → 4 dims
└── sp_LoadFact → 2 facts
      ↓
Reporting views
      ↓
Power BI 5-page dashboard
```

## 📂 Repository Contents

| File | Purpose |
| :--- | :--- |
| `01_create_tables.sql` | Source database DDL (Part A) — creates `EVChargingSource` with 5 tables, keys, constraints |
| `02c_load_full_inserts.sql` | Loads the clean full dataset into `EVChargingSource` (14 stations, 50 chargers, 34,062 sessions) |
| `EVChargingDW_export(1).sql` | Full DW export (Part B) — 13 tables + 5 stored procedures |
| `load_stg_session.sql` | Loads `Stg_Session` with 34,062 clean rows + 1,362 planted dirty rows |
| `reporting_view.sql`, `availability_view.sql`, `rejects_view.sql` | The 3 reporting views for Power BI (`vw_SessionReport`, `vw_AvailabilityReport`, `vw_RejectsReport`) |
| `olap_queries.sql` | OLAP demonstration queries (ROLL-UP, DRILL-DOWN, SLICE, DICE, PIVOT) |
| `verification_queries.sql` | Final verification: row counts, reject breakdown, answer-key match |
| `generate_ev_data.py` | Python seeded generator producing clean + dirty CSVs |
| `stations.csv`, `chargers.csv`, `tariff.csv`, `charger_availability.csv` | Reference data CSVs |
| `charging_sessions.csv` | 34,062 clean sessions |
| `charging_sessions_dirty.csv` | 34,062 + 1,362 planted errors = 35,424 rows |
| `planted_error_detail.csv` | Answer key for the 1,362 planted errors (R01–R05) |
| `EVChargingDashboards.pbix` | Power BI source file (5 pages) |
| `EVChargingDashboards.pdf` | PDF export of all 5 dashboard pages |

## 📊 Dashboard Pages

1. **Session Volume & Time Patterns** — Total 34,062 sessions; 93.32 avg/day; evening peak 17:00–21:00; time band share; weekday 89.52 vs weekend 102.87.
2. **Energy & Duration by Charger Type** — AC vs DC comparison; 629,962.78 kWh total energy; Completed 92.11% / Interrupted 6.03% / Failed 1.86%.
3. **Station Performance** — 14 stations; revenue PKR 44.42M; Islamabad 38.2% vs Rawalpindi 61.8%; station KPI table.
4. **Charger Availability & Uptime** — Avg 1,429.51 min; 99.27% availability; 4 maintenance chargers with 0 minutes in final 14 days; 191,506 total outage minutes.
5. **Data Quality & Rejections** — 1,362 total rejects (3.84%); R01=273, R02=273, R03=272, R04=272, R05=272; 100% match against planted key.

## ✅ Final Verified Counts

| Object | Value |
| :--- | ---: |
| `DimDate` / `DimTime` / `DimStation` / `DimCharger` | 365 / 24 / 14 / 50 |
| `FactChargingSession` | 34,062 |
| `FactChargerAvailability` | 18,250 |
| `Stg_Session` | 35,424 (34,062 valid + 1,362 rejected) |
| `Staging_Rejects` | 1,362 |

## 🛠️ Tools Used

- **MySQL 8.0 + MySQL Workbench** — source DB, staging, warehouse, stored procedures
- **Python (`pandas`, `numpy`)** — seeded synthetic data generator
- **Power BI Desktop (Power Query + DAX)** — 5-page dashboard
- **MySQL Connector/NET** — Power BI ↔ MySQL connection
- **draw.io** — architecture & ER diagrams

## 🔬 Reproducibility

1. Run `01_create_tables.sql` in MySQL Workbench → creates `EVChargingSource`.
2. Run `02c_load_full_inserts.sql` → loads 14 / 50 / 4 / 18,250 / 34,062 rows.
3. Run `EVChargingDW_export(1).sql` → creates `EVChargingDW` with 13 tables and 5 procedures.
4. *(If Error 1449 about definer appears)* run:
   ```sql
   CREATE USER IF NOT EXISTS 'localhost'@'%' IDENTIFIED BY 'TempPass123!';
   GRANT ALL PRIVILEGES ON *.* TO 'localhost'@'%' WITH GRANT OPTION;
   FLUSH PRIVILEGES;
   ```
5. Run `load_stg_session.sql` → populates `Stg_Session` (35,424 rows).
6. Run `USE EVChargingDW; CALL sp_RunETL();` → runs validation, dimensions, and fact loads.
7. Run `reporting_view.sql`, `availability_view.sql`, `rejects_view.sql` → creates 3 reporting views.
8. Open `EVChargingDashboards.pbix` in Power BI Desktop (Connector/NET must be installed).
