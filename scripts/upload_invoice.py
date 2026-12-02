import os
import sys
from datetime import datetime

import pyodbc

from factuur_reader1 import read_invoice

CONN_STR = (
    "Driver={ODBC Driver 18 for SQL Server};"
    "Server=tcp:jeugdhuisdevoerdb.database.windows.net,1433;"
    "Database=jeugdhuisdevoer;"
    "Uid=niek;"
    "Pwd=TumTum2023;"
    "Encrypt=yes;TrustServerCertificate=no;Connection Timeout=30;"
)

SCHEMA = """
IF OBJECT_ID('dbo.Factuur') IS NULL
CREATE TABLE dbo.Factuur (
    DocumentNummer VARCHAR(20)   NOT NULL PRIMARY KEY,
    Datum          DATE          NOT NULL,
    TotaalBedrag   DECIMAL(10,2) NOT NULL
);

IF OBJECT_ID('dbo.FactuurLijn') IS NULL
CREATE TABLE dbo.FactuurLijn (
    LijnId         INT IDENTITY(1,1) PRIMARY KEY,
    DocumentNummer VARCHAR(20)   NOT NULL REFERENCES dbo.Factuur(DocumentNummer),
    Omschrijving   NVARCHAR(200) NOT NULL,
    Aantal         INT           NOT NULL,
    Bedrag         DECIMAL(10,2) NOT NULL
);
"""


def save_invoice(path: str):
    doc_nr, date_str, items, total = read_invoice(path)
    datum = datetime.strptime(date_str, "%d/%m/%y").date()

    with pyodbc.connect(CONN_STR) as conn:  # commit bij succes, rollback bij fout
        cur = conn.cursor()
        cur.execute(SCHEMA)

        cur.execute("SELECT 1 FROM dbo.Factuur WHERE DocumentNummer = ?", doc_nr)
        if cur.fetchone():
            print(f"Factuur {doc_nr} staat al in de database, overgeslagen.")
            return

        cur.execute(
            "INSERT INTO dbo.Factuur (DocumentNummer, Datum, TotaalBedrag) VALUES (?, ?, ?)",
            doc_nr, datum, total,
        )
        cur.executemany(
            "INSERT INTO dbo.FactuurLijn (DocumentNummer, Omschrijving, Aantal, Bedrag) "
            "VALUES (?, ?, ?, ?)",
            [(doc_nr, name, qty, amount) for name, qty, amount in items],
        )
    print(f"Factuur {doc_nr} opgeslagen met {len(items)} lijnen.")


if __name__ == "__main__":
    if len(sys.argv) > 1:
        pad = sys.argv[1]
    else:
        from tkinter import Tk, filedialog
        Tk().withdraw()
        pad = filedialog.askopenfilename(
            title="Kies factuur-PDF", filetypes=[("PDF", "*.pdf *.PDF")]
        )
        if not pad:
            sys.exit("Geen bestand gekozen.")
    save_invoice(pad)
