CREATE OR REPLACE VIEW vw_RejectsReport AS
SELECT
    RejectCode,
    RejectReason,
    COUNT(*) AS RejectCount
FROM Staging_Rejects
GROUP BY RejectCode, RejectReason;

SELECT * FROM vw_RejectsReport ORDER BY RejectCode;