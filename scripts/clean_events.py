"""Transform raw USGS GeoJSON into the processed CSV used by the pipeline."""
from __future__ import annotations

import json
from datetime import datetime, timezone
from pathlib import Path
import csv

ROOT = Path(__file__).resolve().parents[1]
RAW_PATH = ROOT / 'data' / 'raw' / 'usgs_earthquakes_last5years.geojson'
OUT_PATH = ROOT / 'data' / 'processed' / 'events_clean.csv'


def to_iso(ms: int | None) -> str | None:
    if ms is None:
        return None
    dt = datetime.fromtimestamp(ms / 1000, tz=timezone.utc)
    return dt.isoformat().replace('+00:00', 'Z')


def derive_region(place: str | None) -> str:
    if not place:
        return 'Unknown'
    parts = [p.strip() for p in place.split(',') if p.strip()]
    return parts[-1] if parts else place.strip()


def clean() -> int:
    data = json.loads(RAW_PATH.read_text())
    records = data['features']
    events: dict[str, dict] = {}
    for feature in records:
        props = feature.get('properties') or {}
        geom = feature.get('geometry') or {}
        coords = (geom.get('coordinates') or [None, None, None])
        if len(coords) < 3:
            coords = list(coords) + [None] * (3 - len(coords))
        lon, lat, depth = coords[:3]
        event_id = feature.get('id') or props.get('code')
        if not event_id:
            continue
        updated_ms = props.get('updated')
        current = events.get(event_id)
        if current and updated_ms and current.get('updated_ms'):
            if updated_ms <= current['updated_ms']:
                continue
        events[event_id] = {
            'event_id': event_id,
            'time_ms': props.get('time'),
            'updated_ms': updated_ms,
            'latitude': lat,
            'longitude': lon,
            'depth_km': depth,
            'magnitude': props.get('mag'),
            'mag_type': props.get('magType'),
            'event_type': props.get('type'),
            'place': props.get('place'),
            'status': props.get('status'),
            'tsunami': props.get('tsunami'),
            'significance': props.get('sig'),
            'felt_reports': props.get('felt'),
            'cdi': props.get('cdi'),
            'mmi': props.get('mmi'),
            'alert': props.get('alert'),
            'nst': props.get('nst'),
            'dmin': props.get('dmin'),
            'rms': props.get('rms'),
            'gap': props.get('gap'),
            'detail': props.get('detail'),
            'url': props.get('url'),
            'ids': props.get('ids'),
            'sources': props.get('sources'),
            'types': props.get('types'),
        }

    clean_rows: list[dict[str, object]] = []
    for item in events.values():
        try:
            magnitude = float(item['magnitude'])
        except (TypeError, ValueError):
            continue
        if not (-1 <= magnitude <= 10):
            continue
        try:
            latitude = float(item['latitude'])
            longitude = float(item['longitude'])
        except (TypeError, ValueError):
            continue
        if not (-90 <= latitude <= 90 and -180 <= longitude <= 180):
            continue
        depth = item['depth_km']
        try:
            depth = float(depth) if depth is not None else None
        except (TypeError, ValueError):
            depth = None
        if depth is not None and depth < 0:
            depth = None
        time_iso = to_iso(item['time_ms'])
        if time_iso is None:
            continue
        updated_iso = to_iso(item['updated_ms'])
        place = item['place'] or 'Unknown location'
        try:
            tsunami = int(item['tsunami'])
        except (TypeError, ValueError):
            tsunami = 0
        clean_rows.append({
            'event_id': item['event_id'],
            'time_utc': time_iso,
            'updated_utc': updated_iso,
            'latitude': round(latitude, 4),
            'longitude': round(longitude, 4),
            'depth_km': None if depth is None else round(depth, 2),
            'magnitude': round(magnitude, 1),
            'mag_type': (item['mag_type'] or 'unknown').lower(),
            'event_type': item['event_type'] or 'earthquake',
            'place': place,
            'region': derive_region(place),
            'status': (item['status'] or 'unknown').lower(),
            'tsunami': tsunami,
            'significance': item['significance'],
            'felt_reports': item['felt_reports'],
            'cdi': item['cdi'],
            'mmi': item['mmi'],
            'alert': item['alert'],
            'nst': item['nst'],
            'dmin': item['dmin'],
            'rms': item['rms'],
            'gap': item['gap'],
            'detail': item['detail'],
            'url': item['url'],
            'ids': item['ids'],
            'sources': item['sources'],
            'types': item['types'],
        })

    clean_rows.sort(key=lambda row: row['time_utc'])
    fieldnames = [
        'event_id','time_utc','updated_utc','latitude','longitude','depth_km','magnitude','mag_type',
        'event_type','place','region','status','tsunami','significance','felt_reports','cdi','mmi','alert',
        'nst','dmin','rms','gap','detail','url','ids','sources','types'
    ]
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    with OUT_PATH.open('w', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(clean_rows)
    return len(clean_rows)


if __name__ == '__main__':
    total = clean()
    print(f'Wrote {total} rows to {OUT_PATH}')
