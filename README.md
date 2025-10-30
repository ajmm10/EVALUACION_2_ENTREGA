# Mini pipeline de sismos USGS

Este proyecto desarrolla la actividad de la Evaluacion 2: obtener datos reales de sismos de la API de USGS, perfilar el dataset, limpiar y normalizar registros y cargar el resultado en una base SQLite con validaciones automatizadas.

## Datos y supuestos

- Fuente: `https://earthquake.usgs.gov/fdsnws/event/1/query` (formato GeoJSON).
- Ventana temporal: ultimos 5 anos hasta la fecha de descarga.
- Debido al limite maximo de 20k filas del servicio se restringio a magnitud >= 4.5 y se mantuvo el orden por tiempo (valor por defecto, descendente) para conservar los eventos mas recientes.
- El archivo crudo se guarda en `data/raw/usgs_earthquakes_last5years.geojson` y la version curada en `data/processed/events_clean.csv`.

## Reproduccion rapida

1. (Opcional) Volver a descargar datos:
   ```bash
   python3 - <<'PY'
   import datetime, urllib.request
   from pathlib import Path
   end = datetime.date.today()
   start = end - datetime.timedelta(days=365*5)
   url = ('https://earthquake.usgs.gov/fdsnws/event/1/query'
          f'?format=geojson&starttime={start}&endtime={end}'
          '&minmagnitude=4.5&limit=20000')
   data = urllib.request.urlopen(url).read()
   Path('data/raw').mkdir(parents=True, exist_ok=True)
   Path('data/raw/usgs_earthquakes_last5years.geojson').write_bytes(data)
   PY
   ```
2. Regenerar el CSV limpio desde el crudo:
   ```bash
   python3 scripts/clean_events.py
   ```
   (Los notebooks reproducen exactamente la misma logica paso a paso.)
3. Reconstruir la base SQLite desde el CSV existente:
   ```bash
   python3 scripts/rebuild_database.py
   ```
4. Ejecutar verificaciones automaticas:
   ```bash
   pytest
   ```

## Contenido principal

- `notebooks/01_profiling.ipynb`: exploracion inicial del JSON crudo y estadisticas clave del CSV limpio.
- `notebooks/02_clean.ipynb`: reglas de limpieza, deduplicacion y normalizacion de columnas.
- `docs/data_dictionary.md`: catalogo de campos del dataset limpio.
- `sql/schema.sql`: definicion 3NF (eventos, ubicaciones, catalogos, tablas puente) y staging.
- `sql/seed_load.sql`: carga dimension/facto + particionamiento de cadenas (`sources`, `types`, `ids`).
- `sql/verification_queries.sql`: consultas de control para QA manual.
- `scripts/clean_events.py`: limpieza programatica del GeoJSON a CSV.
- `scripts/rebuild_database.py`: aplica el esquema, carga staging y ejecuta los SQL de semillas.
- `tests/test_quality.py`: pruebas de datos (magnitude/lat-lon/tsunami, duplicados y fechas futuras).

## Esquema resumido

```
locations (location_id PK)
mag_types (mag_type_code PK)
event_types (event_type_code PK)
statuses (status_code PK)
alert_levels (alert_code PK)

events (event_id PK, FK a dimensiones anteriores)
event_sources (FK events, FK sources)
event_products (FK events, FK products)
event_aliases (FK events)
```

`locations` almacena `place` y `region` derivados del texto de USGS, lo que evita repetir cadenas largas. `event_sources`, `event_products` y `event_aliases` normalizan los campos formateados como listas en el feed original.

## Great Expectations (GE) - nota rapida

Great Expectations ofrece validaciones reproducibles sobre pandas, Spark y SQL. Para este pipeline se puede integrar en dos lugares:
- Generar un `ExpectationSuite` sobre `events_clean.csv` para versionar reglas como rangos de magnitud, coordenadas y esquema fijo.
- Usar un `SqlAlchemyExecutionEngine` apuntando a `db/earthquakes.sqlite` y definir `expect_column_values_to_be_between` (magnitud, latitud, longitud) y `expect_column_values_to_be_in_set` (tsunami, mag_type).

Pasos basicos:
1. `pip install great_expectations` y `great_expectations init` para crear la carpeta de configuracion.
2. Registrar un `Datasource` de tipo `PandasDatasource` con el CSV procesado.
3. Crear el suite (`great_expectations suite new`) y traducir las pruebas existentes en expectativas equivalentes.
4. Ejecutar `great_expectations checkpoint new` para almacenar resultados y habilitar alertas en CI.

## Consideraciones adicionales

- Todas las fechas se almacenan como texto ISO8601 con sufijo `Z` (UTC).
- Campos con vacios masivos (`mag_error`, `mag_nst`, `location_source`, `mag_source`) fueron omitidos del CSV limpio para simplificar el modelo.
- `region` se deriva del ultimo segmento de `place`; cuando no existe se registra como `Unknown`.
- Si la API levanta limites mas altos (>20k) se puede bajar el umbral de magnitud ajustando el parametro `minmagnitude` y reejecutando el pipeline.
