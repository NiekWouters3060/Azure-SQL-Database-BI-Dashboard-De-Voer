CREATE OR ALTER TRIGGER dbo.trg_Verkoop_Insert_VoorraadLijn
ON dbo.Verkoop
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    ;WITH VerkochtPerDatum AS (
        SELECT
            DoelDatum = COALESCE(PeriodeTot, CAST(SYSUTCDATETIME() AS date)),
            Bier   = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%bier%'   THEN Aantal ELSE 0 END), 0),
            Wijn   = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%wijn%'   THEN Aantal ELSE 0 END), 0),
            Sprite = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%sprite%' THEN Aantal ELSE 0 END), 0),
            Cola   = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%cola%'   THEN Aantal ELSE 0 END), 0),
            Water  = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%water%'  THEN Aantal ELSE 0 END), 0),
            Chips  = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%chips%'  THEN Aantal ELSE 0 END), 0)
        FROM inserted
        GROUP BY COALESCE(PeriodeTot, CAST(SYSUTCDATETIME() AS date))
    )
    -- 1. Bestaande rij voor dezelfde datum bijwerken
    UPDATE v
    SET
        v.Bier   = COALESCE(v.Bier, 0)   - vk.Bier,
        v.Wijn   = COALESCE(v.Wijn, 0)   - vk.Wijn,
        v.Sprite = COALESCE(v.Sprite, 0) - vk.Sprite,
        v.Cola   = COALESCE(v.Cola, 0)   - vk.Cola,
        v.Water  = COALESCE(v.Water, 0)  - vk.Water,
        v.Chips  = COALESCE(v.Chips, 0)  - vk.Chips
    FROM dbo.Voorraad v
    INNER JOIN VerkochtPerDatum vk
        ON v.Datum = vk.DoelDatum;

    -- 2. Alleen een nieuwe rij maken als er voor die datum nog geen rij bestaat
    ;WITH VerkochtPerDatum AS (
        SELECT
            DoelDatum = COALESCE(PeriodeTot, CAST(SYSUTCDATETIME() AS date)),
            Bier   = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%bier%'   THEN Aantal ELSE 0 END), 0),
            Wijn   = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%wijn%'   THEN Aantal ELSE 0 END), 0),
            Sprite = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%sprite%' THEN Aantal ELSE 0 END), 0),
            Cola   = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%cola%'   THEN Aantal ELSE 0 END), 0),
            Water  = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%water%'  THEN Aantal ELSE 0 END), 0),
            Chips  = COALESCE(SUM(CASE WHEN LOWER(LTRIM(RTRIM(Artikel))) LIKE '%chips%'  THEN Aantal ELSE 0 END), 0)
        FROM inserted
        GROUP BY COALESCE(PeriodeTot, CAST(SYSUTCDATETIME() AS date))
    )
    INSERT INTO dbo.Voorraad (Bier, Wijn, Sprite, Cola, Water, Chips, Datum)
    SELECT
        COALESCE(prev.Bier, 0)   - vk.Bier,
        COALESCE(prev.Wijn, 0)   - vk.Wijn,
        COALESCE(prev.Sprite, 0) - vk.Sprite,
        COALESCE(prev.Cola, 0)   - vk.Cola,
        COALESCE(prev.Water, 0)  - vk.Water,
        COALESCE(prev.Chips, 0)  - vk.Chips,
        vk.DoelDatum
    FROM VerkochtPerDatum vk
    OUTER APPLY (
        SELECT TOP (1) Bier, Wijn, Sprite, Cola, Water, Chips
        FROM dbo.Voorraad
        WHERE Datum < vk.DoelDatum
        ORDER BY Datum DESC
    ) prev
    WHERE NOT EXISTS (
        SELECT 1
        FROM dbo.Voorraad v
        WHERE v.Datum = vk.DoelDatum
    );
END;
GO