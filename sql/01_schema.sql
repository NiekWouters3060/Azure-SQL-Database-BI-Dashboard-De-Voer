-- De Voer data platform: database structure (no data)
-- Run this before the trigger script (03_trigger_voorraad.sql).

-- Invoices (header)
CREATE TABLE dbo.Factuur (
    DocumentNummer varchar(20)   NOT NULL,
    Datum          date          NOT NULL,
    TotaalBedrag   decimal(10,2) NOT NULL,
    CONSTRAINT PK_Factuur PRIMARY KEY (DocumentNummer)
);

-- Invoice lines
CREATE TABLE dbo.FactuurLijn (
    LijnId         int IDENTITY(1,1) NOT NULL,
    DocumentNummer varchar(20)       NOT NULL,
    Omschrijving   nvarchar(200)     NOT NULL,
    Aantal         int               NOT NULL,
    Bedrag         decimal(10,2)     NOT NULL,
    CONSTRAINT PK_FactuurLijn PRIMARY KEY (LijnId),
    CONSTRAINT FK_FactuurLijn_Factuur
        FOREIGN KEY (DocumentNummer) REFERENCES dbo.Factuur (DocumentNummer)
);

-- Members
CREATE TABLE dbo.Leden (
    LidID      int IDENTITY(1,1) NOT NULL,
    Voornaam   varchar(50)       NOT NULL,
    Achternaam varchar(50)       NOT NULL,
    Email      varchar(100)      NULL,
    CONSTRAINT PK_Leden PRIMARY KEY (LidID)
);

-- Sales (weekly SumUp article report)
CREATE TABLE dbo.Verkoop (
    VerkoopId   int IDENTITY(1,1) NOT NULL,
    PeriodeVan  date              NOT NULL,
    PeriodeTot  date              NOT NULL,
    Artikel     nvarchar(100)     NOT NULL,
    Variant     nvarchar(100)     NULL,
    Categorie   nvarchar(100)     NULL,
    Aantal      int               NOT NULL,
    Valuta      char(3)           NOT NULL,
    Bedrag      decimal(10,2)     NOT NULL,
    Bronbestand nvarchar(260)     NOT NULL,
    IngelezenOp datetime2         NOT NULL,
    CONSTRAINT PK_Verkoop PRIMARY KEY (VerkoopId)
);

-- Stock snapshots per date (updated by the trigger on dbo.Verkoop)
CREATE TABLE dbo.Voorraad (
    Bier   int  NULL,
    Wijn   int  NULL,
    Sprite int  NULL,
    Cola   int  NULL,
    Water  int  NULL,
    Chips  int  NULL,
    Datum  date NULL
);
