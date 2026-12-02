# De Voer Data Platform

A lightweight Azure SQL database that keeps track of **invoices, sales, stock and members** for Youth Café *De Voer* (Bertem, Belgium), a volunteer-run non-profit.

I built it to save the board time: supplier invoices and the weekly sales report are loaded by two Python scripts, and stock levels update automatically from the sales data.

> **Note:** this repository contains the database structure, scripts and documentation only. It contains **no real data** (no sales, invoices or member details) and no credentials.

## What it does

- **Invoices:** invoices from the brewery are loaded automatically by a Python script into `Factuur` (header) and `FactuurLijn` (lines).
- **Sales:** the weekly article report (sales) is downloaded from SumUp and loaded by a second Python script into `Verkoop`.
- **Stock:** every time sales rows are inserted, a database trigger updates the `Voorraad` (stock) table, so no manual stock counting sheet is needed.
- **Members:** a simple `Leden` table with member names and e-mail addresses.
- **Reporting:** a Power BI dashboard reads from these tables.

## Data flow

```mermaid
flowchart LR
    A["Brewery invoices"] --> B["Python: invoice upload"]
    B --> C[("Factuur + FactuurLijn")]
    D["SumUp weekly article report"] --> E["Python: sales upload"]
    E --> F[("Verkoop")]
    F -->|"AFTER INSERT trigger"| G[("Voorraad")]
    C --> H["Power BI dashboard"]
    F --> H
    G --> H
```

## Database schema

```mermaid
erDiagram
    Factuur ||--o{ FactuurLijn : "has lines (DocumentNummer)"

    Factuur {
        varchar DocumentNummer PK
        date Datum
        decimal TotaalBedrag
    }
    FactuurLijn {
        int LijnId PK
        varchar DocumentNummer FK
        nvarchar Omschrijving
        int Aantal
        decimal Bedrag
    }
    Verkoop {
        int VerkoopId PK
        date PeriodeVan
        date PeriodeTot
        nvarchar Artikel
        nvarchar Variant
        nvarchar Categorie
        int Aantal
        char Valuta
        decimal Bedrag
        nvarchar Bronbestand
        datetime2 IngelezenOp
    }
    Voorraad {
        date Datum
        int Bier
        int Wijn
        int Sprite
        int Cola
        int Water
        int Chips
    }
    Leden {
        int LidID PK
        varchar Voornaam
        varchar Achternaam
        varchar Email
    }
```

| Table | Purpose |
|---|---|
| `Factuur` | One row per supplier invoice (document number, date, total amount). |
| `FactuurLijn` | Invoice lines (description, quantity, amount), linked to `Factuur` by `DocumentNummer`. |
| `Verkoop` | Sales per article and period, as exported by SumUp. Stores the source file name (`Bronbestand`) and the load time (`IngelezenOp`) for traceability. |
| `Voorraad` | Stock snapshot per date for beer, wine, Sprite, Cola, water and chips. |
| `Leden` | Members (name and e-mail). |

## How the stock update works

The trigger `trg_Verkoop_Insert_VoorraadLijn` (see [`sql/03_trigger_voorraad.sql`](sql/03_trigger_voorraad.sql)) runs after every insert on `Verkoop`:

1. Inserted sales rows are grouped by their end date (`PeriodeTot`, or today if empty).
2. Article names are matched to stock categories (beer, wine, Sprite, Cola, water, chips) with a case-insensitive `LIKE` on the article name.
3. If a `Voorraad` row already exists for that date, the sold quantities are subtracted from it.
4. If not, a new row is created from the most recent earlier stock row, minus the sold quantities.

## Repository structure

```
de-voer-data-platform/
├── README.md
├── .gitignore
├── .env.example            # empty template for connection settings
├── sql/
│   ├── 01_schema.sql       # CREATE TABLE statements (structure only)
│   ├── 02_sample_data.sql  # synthetic example rows (optional)
│   └── 03_trigger_voorraad.sql
├── scripts/
│   ├── upload_invoice.py   # loads brewery invoices into Factuur / FactuurLijn
│   └── upload_sumup.py     # loads the weekly SumUp article report into Verkoop
└── docs/
    └── dashboard.png       # anonymised screenshot (optional)
```

## Setup

1. Create an Azure SQL database and run the scripts in `sql/` in order.
2. Copy `.env.example` to `.env` and fill in your own connection settings. The `.env` file is ignored by Git and must never be committed.
3. Install the Python dependencies: `pip install -r requirements.txt`
4. Weekly routine:
   - Download the article report (sales) from SumUp and run `python scripts/upload_sumup.py <file>`.
   - Run `python scripts/upload_invoice.py <file>` when a new invoice from the brewery arrives.

## Tech stack

Azure SQL Database (serverless), T-SQL (tables, trigger), Python, Power BI.

## Possible improvements

- Guard against loading the same weekly SumUp file twice (for example a unique key on source file and article), since a duplicate load would subtract stock twice.
- Add stock increases from invoice lines, so deliveries update `Voorraad` automatically.
- Schedule the uploads instead of running them by hand.
- Add basic tests for the invoice and sales parsers.

## Context

Built for Youth Café De Voer, a non-profit run by volunteers, to reduce the administrative workload of the board.
