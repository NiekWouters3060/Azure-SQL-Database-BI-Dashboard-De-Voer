import csv
import os
import re
import sys
from datetime import date
from decimal import Decimal
from pathlib import Path

PATROON = re.compile(r"(\d{4}-\d{2}-\d{2})_(\d{4}-\d{2}-\d{2})")


def be_to_decimal(s: str) -> Decimal:
    """'1.029,69' -> 1029.69"""
    s = (s or "0").strip().replace(".", "").replace(",", ".")
    return Decimal(s or "0")


def lees_rapport(pad: Path):
    m = PATROON.search(pad.name)
    if not m:
        raise SystemExit(f"Geen periode in bestandsnaam: {pad.name} "
                         "(verwacht artikelenreport-JJJJ-MM-DD_JJJJ-MM-DD.csv)")
    van, tot = date.fromisoformat(m.group(1)), date.fromisoformat(m.group(2))

    rijen = []
    with open(pad, newline="", encoding="utf-8-sig") as f:
        for r in csv.DictReader(f):
            if not r["Naam van artikel"].strip():
                continue
            rijen.append((
                van, tot,
                r["Naam van artikel"].strip(),
                (r["Naam van variant"] or "").strip() or None,
                (r["Categorie"] or "").strip() or None,
                int(r["Aantal"]),
                (r["Valuta"] or "EUR").strip(),
                be_to_decimal(r["Bedrag"]),
                pad.name,
            ))
    return rijen


def kies_bestanden():
    from tkinter import Tk, filedialog
    root = Tk()
    root.withdraw()
    root.attributes("-topmost", True)
    paden = filedialog.askopenfilenames(
        title="Kies het SumUp artikelenrapport (CSV)",
        initialdir=str(Path.home() / "Downloads"),
        filetypes=[("CSV", "*.csv *.CSV")],
    )
    return [Path(p) for p in paden]


def verbind():
    import getpass
    import pyodbc
    server = os.environ.get("SQL_SERVER", "jeugdhuisdevoerdb.database.windows.net")
    database = os.environ.get("SQL_DATABASE", "jeugdhuisdevoer")
    user = os.environ.get("SQL_USER") or input("SQL gebruikersnaam: ")
    pwd = os.environ.get("SQL_PASSWORD") or getpass.getpass("SQL wachtwoord: ")
    return pyodbc.connect(
        "DRIVER={ODBC Driver 18 for SQL Server};"
        f"SERVER={server};DATABASE={database};UID={user};PWD={pwd};"
        "Encrypt=yes;TrustServerCertificate=no;"
    )


def main():
    args = sys.argv[1:]
    dry = "--dry-run" in args
    paden = [Path(a) for a in args if not a.startswith("--")]
    if not paden:
        paden = kies_bestanden()
        if not paden:
            sys.exit("Geen bestand gekozen.")

    conn = None if dry else verbind()
    for pad in paden:
        rijen = lees_rapport(pad)
        print(f"\n{pad.name}  ({rijen[0][0]} t/m {rijen[0][1]})")
        for r in rijen:
            print(f"  {r[5]:>4} x {r[2]:<20} EUR {r[7]:>8}")
        if dry:
            continue

        cur = conn.cursor()
        cur.execute("SELECT COUNT(*) FROM dbo.Verkoop WHERE PeriodeVan=? AND PeriodeTot=?",
                    rijen[0][0], rijen[0][1])
        if cur.fetchone()[0] > 0:
            print("  -> Deze periode staat al in Verkoop, overgeslagen.")
            continue
        cur.executemany(
            "INSERT INTO dbo.Verkoop (PeriodeVan, PeriodeTot, Artikel, Variant, Categorie,"
            " Aantal, Valuta, Bedrag, Bronbestand) VALUES (?,?,?,?,?,?,?,?,?)", rijen)
        conn.commit()
        print("  -> Ingelezen in Verkoop.")

    if conn:
        cur = conn.cursor()
        cur.execute("SELECT * FROM dbo.HuidigeVoorraad")
        kolommen = [c[0] for c in cur.description]
        for rij in cur.fetchall():
            print("\nHuidige voorraad: " + ", ".join(f"{k} {v}" for k, v in zip(kolommen, rij)))
        conn.close()


if __name__ == "__main__":
    main()

