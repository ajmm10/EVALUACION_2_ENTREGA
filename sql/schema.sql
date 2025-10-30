PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS event_aliases;
DROP TABLE IF EXISTS event_products;
DROP TABLE IF EXISTS event_sources;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS sources;
DROP TABLE IF EXISTS events;
DROP TABLE IF EXISTS locations;
DROP TABLE IF EXISTS alert_levels;
DROP TABLE IF EXISTS statuses;
DROP TABLE IF EXISTS event_types;
DROP TABLE IF EXISTS mag_types;
DROP TABLE IF EXISTS staging_events;

CREATE TABLE staging_events (
    event_id TEXT,
    time_utc TEXT,
    updated_utc TEXT,
    latitude TEXT,
    longitude TEXT,
    depth_km TEXT,
    magnitude TEXT,
    mag_type TEXT,
    event_type TEXT,
    place TEXT,
    region TEXT,
    status TEXT,
    tsunami TEXT,
    significance TEXT,
    felt_reports TEXT,
    cdi TEXT,
    mmi TEXT,
    alert TEXT,
    nst TEXT,
    dmin TEXT,
    rms TEXT,
    gap TEXT,
    detail TEXT,
    url TEXT,
    ids TEXT,
    sources TEXT,
    types TEXT
);

CREATE TABLE mag_types (
    mag_type_code TEXT PRIMARY KEY,
    description TEXT
);

CREATE TABLE event_types (
    event_type_code TEXT PRIMARY KEY,
    description TEXT
);

CREATE TABLE statuses (
    status_code TEXT PRIMARY KEY,
    description TEXT
);

CREATE TABLE alert_levels (
    alert_code TEXT PRIMARY KEY,
    severity INTEGER NOT NULL,
    description TEXT
);

CREATE TABLE locations (
    location_id INTEGER PRIMARY KEY AUTOINCREMENT,
    place_description TEXT NOT NULL,
    region TEXT NOT NULL,
    UNIQUE(place_description, region)
);

CREATE TABLE events (
    event_id TEXT PRIMARY KEY,
    location_id INTEGER NOT NULL,
    mag_type_code TEXT NOT NULL,
    event_type_code TEXT NOT NULL,
    status_code TEXT NOT NULL,
    alert_code TEXT,
    time_utc TEXT NOT NULL,
    updated_utc TEXT,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    depth_km REAL,
    magnitude REAL NOT NULL,
    tsunami INTEGER NOT NULL CHECK(tsunami IN (0,1)),
    significance INTEGER,
    felt_reports INTEGER,
    cdi REAL,
    mmi REAL,
    nst INTEGER,
    dmin REAL,
    rms REAL,
    gap REAL,
    detail_url TEXT,
    public_url TEXT,
    FOREIGN KEY (location_id) REFERENCES locations(location_id),
    FOREIGN KEY (mag_type_code) REFERENCES mag_types(mag_type_code),
    FOREIGN KEY (event_type_code) REFERENCES event_types(event_type_code),
    FOREIGN KEY (status_code) REFERENCES statuses(status_code),
    FOREIGN KEY (alert_code) REFERENCES alert_levels(alert_code)
);

CREATE TABLE sources (
    source_code TEXT PRIMARY KEY,
    description TEXT
);

CREATE TABLE products (
    product_code TEXT PRIMARY KEY,
    description TEXT
);

CREATE TABLE event_sources (
    event_id TEXT NOT NULL,
    source_code TEXT NOT NULL,
    PRIMARY KEY (event_id, source_code),
    FOREIGN KEY (event_id) REFERENCES events(event_id) ON DELETE CASCADE,
    FOREIGN KEY (source_code) REFERENCES sources(source_code)
);

CREATE TABLE event_products (
    event_id TEXT NOT NULL,
    product_code TEXT NOT NULL,
    PRIMARY KEY (event_id, product_code),
    FOREIGN KEY (event_id) REFERENCES events(event_id) ON DELETE CASCADE,
    FOREIGN KEY (product_code) REFERENCES products(product_code)
);

CREATE TABLE event_aliases (
    event_id TEXT NOT NULL,
    alias_code TEXT NOT NULL,
    PRIMARY KEY (event_id, alias_code),
    FOREIGN KEY (event_id) REFERENCES events(event_id) ON DELETE CASCADE
);

CREATE INDEX idx_events_time ON events(time_utc);
CREATE INDEX idx_events_region ON events(location_id);
CREATE INDEX idx_events_mag ON events(magnitude);
