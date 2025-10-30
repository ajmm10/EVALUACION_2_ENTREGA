import sqlite3
from pathlib import Path
from datetime import datetime, timezone

DB_PATH = Path(__file__).resolve().parents[1] / 'db' / 'earthquakes.sqlite'


def get_conn():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def test_event_primary_key_unique():
    conn = get_conn()
    cur = conn.execute("SELECT COUNT(*) AS total, COUNT(DISTINCT event_id) AS unique_ids FROM events")
    row = cur.fetchone()
    conn.close()
    assert row["total"] == row["unique_ids"], "event_id duplicates detected"


def test_magnitude_range():
    conn = get_conn()
    cur = conn.execute("SELECT MIN(magnitude) AS min_mag, MAX(magnitude) AS max_mag FROM events")
    row = cur.fetchone()
    conn.close()
    assert row["min_mag"] >= -1, f"Minimum magnitude {row['min_mag']} below expected range"
    assert row["max_mag"] <= 10, f"Maximum magnitude {row['max_mag']} above expected range"


def test_coordinates_bounds():
    conn = get_conn()
    cur = conn.execute("SELECT COUNT(*) FROM events WHERE latitude < -90 OR latitude > 90 OR longitude < -180 OR longitude > 180")
    row = cur.fetchone()
    conn.close()
    assert row[0] == 0, "Found events with coordinates outside valid bounds"


def test_depth_non_negative():
    conn = get_conn()
    cur = conn.execute("SELECT COUNT(*) FROM events WHERE depth_km < 0")
    row = cur.fetchone()
    conn.close()
    assert row[0] == 0, "Found negative depths"


def test_time_not_future():
    conn = get_conn()
    cur = conn.execute("SELECT MAX(time_utc) FROM events")
    max_time = cur.fetchone()[0]
    conn.close()
    if max_time:
        latest = datetime.fromisoformat(max_time.replace('Z', '+00:00'))
        assert latest <= datetime.now(timezone.utc), f"Event timestamp {latest} lies in the future"


def test_tsunami_values():
    conn = get_conn()
    cur = conn.execute("SELECT DISTINCT tsunami FROM events")
    values = {row[0] for row in cur.fetchall()}
    conn.close()
    assert values.issubset({0, 1}), f"Unexpected tsunami flags: {values}"
