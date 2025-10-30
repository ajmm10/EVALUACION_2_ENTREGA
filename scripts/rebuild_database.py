"""Utility to rebuild db/earthquakes.sqlite from the processed CSV."""
from __future__ import annotations

import csv
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DB_PATH = ROOT / 'db' / 'earthquakes.sqlite'
SCHEMA_PATH = ROOT / 'sql' / 'schema.sql'
SEED_PATH = ROOT / 'sql' / 'seed_load.sql'
CSV_PATH = ROOT / 'data' / 'processed' / 'events_clean.csv'


def apply_schema(conn: sqlite3.Connection) -> None:
    conn.executescript(SCHEMA_PATH.read_text())


def load_staging(conn: sqlite3.Connection) -> None:
    with CSV_PATH.open() as f:
        reader = csv.DictReader(f)
        columns = reader.fieldnames or []
        placeholders = ','.join('?' for _ in columns)
        rows = [tuple(row[col] for col in columns) for row in reader]
    conn.executemany(
        f"INSERT INTO staging_events ({','.join(columns)}) VALUES ({placeholders})",
        rows,
    )


def run_seed(conn: sqlite3.Connection) -> None:
    conn.executescript(SEED_PATH.read_text())


def rebuild() -> None:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    if DB_PATH.exists():
        DB_PATH.unlink()
    conn = sqlite3.connect(DB_PATH)
    try:
        apply_schema(conn)
        load_staging(conn)
        run_seed(conn)
        conn.commit()
    finally:
        conn.close()


if __name__ == '__main__':
    rebuild()
    print(f"Rebuilt SQLite database at {DB_PATH}")
