EV Charging Intelligence — DWBI Lab Project
============================================

Team Members:
- Khansa    — Part A: Source database & synthetic data
- Zainab    — Part B: Staging, DW schema, ETL stored procedures
- Alishba   — Part C: ETL execution, validation & Power BI dashboard

Submitted To: Ms. Ifrah Mahnoor

Folder Contents:
- 01_Project_Report/    — Final report (DOCX + PDF)
- 02_Dataset/           — Clean and dirty CSVs used by the pipeline
- 03_SQL_Scripts/       — Source DDL, DW export, reporting views, OLAP & verification queries
- 04_ETL_and_Generator/ — Python synthetic data generator
- 05_Dashboard/         — Power BI .pbix file + PDF export of the 5-page dashboard
- 06_Screenshots/       — All screenshots referenced in the report

Reproducibility:
1. Run 01_create_tables.sql in MySQL 8.0 Workbench (creates EVChargingSource).
2. Run 02c_load_full_inserts.sql (loads clean 14 stations, 50 chargers, 34,062 sessions).
3. Run EVChargingDW_export(1).sql (creates EVChargingDW + 5 stored procedures).
4. Create user 'localhost'@'%' if needed (see report Section C.2).
5. Load Stg_Session: 34,062 clean rows + plant 1,362 dirty rows (see report Section C.3).
6. CALL sp_RunETL(); — runs validation, dimensions and fact load.
7. Run 03_create_reporting_views.sql.
8. Open 05_Dashboard/EVChargingDashboard_Alishba_Final.pbix in Power BI Desktop.

Final Verified Counts:
- FactChargingSession        : 34,062
- FactChargerAvailability    : 18,250
- Staging_Rejects            : 1,362 (R01=273, R02=273, R03=272, R04=272, R05=272)
- DimDate / DimTime / DimStation / DimCharger : 365 / 24 / 14 / 50