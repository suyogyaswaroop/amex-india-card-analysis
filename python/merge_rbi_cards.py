"""
Merge RBI monthly "ATM, Acceptance Infrastructure and Card Statistics" Excel files
into ONE tidy table (one row per bank per month), credit-card columns only.

Usage:
    python merge_rbi_cards.py "<path to main folder>" "<output csv path>"

Example (Windows):
    python merge_rbi_cards.py "C:\\Users\\you\\Documents\\RBI_data" "rbi_credit_cards.csv"

Needs: pip install pandas openpyxl
"""
import re
import sys
from datetime import datetime
from pathlib import Path

import openpyxl
import pandas as pd

# --- Column positions in each RBI sheet (0-based; same in all months we checked) ---
COL = {
    "sr_no": 1,
    "bank": 2,
    "credit_cards_outstanding": 9,   # month-end count of credit cards
    "pos_volume": 11,                # number of transactions at PoS terminals
    "pos_value_rs000": 12,           # value at PoS, in Rs '000
    "online_volume": 13,             # number of online (e-com) transactions
    "online_value_rs000": 14,        # value online, in Rs '000
    "other_volume": 15,              # mail/tele-order etc.
    "other_value_rs000": 16,
    "atm_cash_volume": 17,           # cash withdrawals at ATMs
    "atm_cash_value_rs000": 18,
}

SECTIONS = {
    "Public Sector Banks", "Private Sector Banks", "Foreign Banks",
    "Payment Banks", "Small Finance Banks",
}


def month_from_title(ws):
    """Read 'for the Month of April 2023' from the sheet title row, as a check."""
    for row in ws.iter_rows(min_row=1, max_row=5, values_only=True):
        for cell in row:
            if isinstance(cell, str) and "Month of" in cell:
                text = cell.split("Month of")[-1].strip()
                try:
                    return datetime.strptime(text, "%B %Y").strftime("%Y-%m")
                except ValueError:
                    return None
    return None


def read_one_file(path):
    ws = openpyxl.load_workbook(path, data_only=True).worksheets[0]  # sheet names differ by month
    file_month = re.search(r"(\d{4})-(\d{2})", path.name)
    file_month = f"{file_month.group(1)}-{file_month.group(2)}" if file_month else None
    title_month = month_from_title(ws)
    if file_month != title_month:
        print(f"  WARNING {path.name}: filename month {file_month} != title month {title_month}")

    rows, section = [], None
    for r in ws.iter_rows(values_only=True):
        first, bank = r[COL["sr_no"]], r[COL["bank"]]
        if isinstance(first, str) and first.strip().startswith("The data is provisional"):
            break                                   # everything after this is footnotes
        if isinstance(first, str) and first.strip() in SECTIONS and bank is None:
            section = first.strip()
            continue
        is_bank = isinstance(first, (int, float)) and isinstance(bank, str)
        is_total = isinstance(first, str) and first.strip() == "Total"
        if not (is_bank or is_total):
            continue
        rec = {"month": title_month or file_month,
               "bank": "TOTAL" if is_total else bank.strip().upper(),
               "section": "Total" if is_total else section}
        for name, idx in COL.items():
            if name in ("sr_no", "bank"):
                continue
            rec[name] = r[idx] if isinstance(r[idx], (int, float)) else 0
        rows.append(rec)
    return pd.DataFrame(rows)


def main(folder, out_csv):
    files = sorted(p for p in Path(folder).rglob("*") if p.suffix.lower() == ".xlsx")
    print(f"Found {len(files)} Excel files")
    frames = []
    for f in files:
        print("Reading", f.name)
        frames.append(read_one_file(f))
    df = pd.concat(frames, ignore_index=True).sort_values(["month", "bank"])

    # ---------------- Quality checks ----------------
    months = sorted(df["month"].unique())
    print("\n=== CHECKS ===")
    print(f"Months loaded: {len(months)} ({months[0]} to {months[-1]})")
    dup = df.duplicated(["month", "bank"]).sum()
    print(f"Duplicate month+bank rows: {dup} (should be 0)")
    amex = df[df["bank"].str.contains("AMERICAN EXPRESS")]
    print(f"Amex rows: {len(amex)} (should equal months loaded); Amex cards min/max: "
          f"{amex['credit_cards_outstanding'].min():,.0f} / {amex['credit_cards_outstanding'].max():,.0f}")
    banks = df[df["bank"] != "TOTAL"].groupby("month")["credit_cards_outstanding"].sum()
    tot = df[df["bank"] == "TOTAL"].set_index("month")["credit_cards_outstanding"]
    gap = ((banks - tot).abs() / tot).max() if len(tot) else float("nan")
    print(f"Largest gap between sum of banks and RBI 'Total' row (cards): {gap:.4%} (should be ~0)")
    print("Months missing Amex:", [m for m in months if m not in set(amex['month'])] or "none")

    df.to_csv(out_csv, index=False)
    print(f"\nSaved {len(df)} rows to {out_csv}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1], sys.argv[2])
