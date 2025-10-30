BEGIN TRANSACTION;

DELETE FROM event_aliases;
DELETE FROM event_products;
DELETE FROM event_sources;
DELETE FROM products;
DELETE FROM sources;
DELETE FROM events;
DELETE FROM locations;
DELETE FROM alert_levels;
DELETE FROM statuses;
DELETE FROM event_types;
DELETE FROM mag_types;

INSERT OR IGNORE INTO mag_types (mag_type_code, description)
SELECT DISTINCT TRIM(mag_type), 'USGS magnitude type'
FROM staging_events
WHERE TRIM(IFNULL(mag_type, '')) <> '';

INSERT OR IGNORE INTO event_types (event_type_code, description)
SELECT DISTINCT TRIM(event_type), 'USGS event type'
FROM staging_events
WHERE TRIM(IFNULL(event_type, '')) <> '';

INSERT OR IGNORE INTO statuses (status_code, description)
SELECT DISTINCT TRIM(status), 'Workflow status reported por USGS'
FROM staging_events
WHERE TRIM(IFNULL(status, '')) <> '';

INSERT OR IGNORE INTO alert_levels (alert_code, severity, description)
VALUES
    ('green', 1, 'Low impact'),
    ('yellow', 2, 'Monitor'),
    ('orange', 3, 'Significant impact'),
    ('red', 4, 'Severe impact');

INSERT OR IGNORE INTO locations (place_description, region)
SELECT DISTINCT
    TRIM(COALESCE(place, 'Unknown location')),
    TRIM(COALESCE(NULLIF(region, ''), 'Unknown'))
FROM staging_events;

INSERT INTO events (
    event_id, location_id, mag_type_code, event_type_code, status_code, alert_code,
    time_utc, updated_utc, latitude, longitude, depth_km, magnitude,
    tsunami, significance, felt_reports, cdi, mmi, nst, dmin, rms, gap,
    detail_url, public_url
)
SELECT
    s.event_id,
    l.location_id,
    s.mag_type,
    s.event_type,
    s.status,
    NULLIF(s.alert, ''),
    s.time_utc,
    NULLIF(s.updated_utc, ''),
    CAST(s.latitude AS REAL),
    CAST(s.longitude AS REAL),
    CAST(NULLIF(s.depth_km, '') AS REAL),
    CAST(s.magnitude AS REAL),
    CAST(COALESCE(NULLIF(s.tsunami, ''), '0') AS INTEGER),
    CAST(NULLIF(s.significance, '') AS INTEGER),
    CAST(NULLIF(s.felt_reports, '') AS INTEGER),
    CAST(NULLIF(s.cdi, '') AS REAL),
    CAST(NULLIF(s.mmi, '') AS REAL),
    CAST(NULLIF(s.nst, '') AS INTEGER),
    CAST(NULLIF(s.dmin, '') AS REAL),
    CAST(NULLIF(s.rms, '') AS REAL),
    CAST(NULLIF(s.gap, '') AS REAL),
    NULLIF(s.detail, ''),
    NULLIF(s.url, '')
FROM staging_events s
JOIN locations l
  ON l.place_description = TRIM(COALESCE(s.place, 'Unknown location'))
 AND l.region = TRIM(COALESCE(NULLIF(s.region, ''), 'Unknown'));

WITH RECURSIVE source_tokens(event_id, token, rest) AS (
    SELECT event_id,
           TRIM(SUBSTR(COALESCE(sources, ''), 1, INSTR(COALESCE(sources, '') || ',', ',') - 1)),
           SUBSTR(COALESCE(sources, '') || ',', INSTR(COALESCE(sources, '') || ',', ',') + 1)
    FROM staging_events
    UNION ALL
    SELECT event_id,
           TRIM(SUBSTR(rest, 1, INSTR(rest, ',') - 1)),
           SUBSTR(rest, INSTR(rest, ',') + 1)
    FROM source_tokens
    WHERE rest <> ''
)
INSERT OR IGNORE INTO sources (source_code)
SELECT DISTINCT token FROM source_tokens WHERE token <> '';

WITH RECURSIVE source_map(event_id, token, rest) AS (
    SELECT event_id,
           TRIM(SUBSTR(COALESCE(sources, ''), 1, INSTR(COALESCE(sources, '') || ',', ',') - 1)),
           SUBSTR(COALESCE(sources, '') || ',', INSTR(COALESCE(sources, '') || ',', ',') + 1)
    FROM staging_events
    UNION ALL
    SELECT event_id,
           TRIM(SUBSTR(rest, 1, INSTR(rest, ',') - 1)),
           SUBSTR(rest, INSTR(rest, ',') + 1)
    FROM source_map
    WHERE rest <> ''
)
INSERT OR IGNORE INTO event_sources (event_id, source_code)
SELECT event_id, token
FROM source_map
WHERE token <> '';

WITH RECURSIVE product_tokens(event_id, token, rest) AS (
    SELECT event_id,
           TRIM(SUBSTR(COALESCE(types, ''), 1, INSTR(COALESCE(types, '') || ',', ',') - 1)),
           SUBSTR(COALESCE(types, '') || ',', INSTR(COALESCE(types, '') || ',', ',') + 1)
    FROM staging_events
    UNION ALL
    SELECT event_id,
           TRIM(SUBSTR(rest, 1, INSTR(rest, ',') - 1)),
           SUBSTR(rest, INSTR(rest, ',') + 1)
    FROM product_tokens
    WHERE rest <> ''
)
INSERT OR IGNORE INTO products (product_code, description)
SELECT DISTINCT token, 'USGS product type'
FROM product_tokens
WHERE token <> '';

WITH RECURSIVE product_map(event_id, token, rest) AS (
    SELECT event_id,
           TRIM(SUBSTR(COALESCE(types, ''), 1, INSTR(COALESCE(types, '') || ',', ',') - 1)),
           SUBSTR(COALESCE(types, '') || ',', INSTR(COALESCE(types, '') || ',', ',') + 1)
    FROM staging_events
    UNION ALL
    SELECT event_id,
           TRIM(SUBSTR(rest, 1, INSTR(rest, ',') - 1)),
           SUBSTR(rest, INSTR(rest, ',') + 1)
    FROM product_map
    WHERE rest <> ''
)
INSERT OR IGNORE INTO event_products (event_id, product_code)
SELECT event_id, token
FROM product_map
WHERE token <> '';

WITH RECURSIVE alias_tokens(event_id, token, rest) AS (
    SELECT event_id,
           TRIM(SUBSTR(COALESCE(ids, ''), 1, INSTR(COALESCE(ids, '') || ',', ',') - 1)),
           SUBSTR(COALESCE(ids, '') || ',', INSTR(COALESCE(ids, '') || ',', ',') + 1)
    FROM staging_events
    UNION ALL
    SELECT event_id,
           TRIM(SUBSTR(rest, 1, INSTR(rest, ',') - 1)),
           SUBSTR(rest, INSTR(rest, ',') + 1)
    FROM alias_tokens
    WHERE rest <> ''
)
INSERT OR IGNORE INTO event_aliases (event_id, alias_code)
SELECT event_id, token
FROM alias_tokens
WHERE token <> '';

COMMIT;
