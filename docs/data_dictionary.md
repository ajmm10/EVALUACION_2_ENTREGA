# Data Dictionary - Earthquake Events

| column | type | description and rules |
| --- | --- | --- |
| event_id | string | Identificador unico reportado por USGS; se usa como clave primaria en el modelo. |
| time_utc | datetime (ISO 8601) | Momento exacto del sismo en UTC derivado del epoch en milisegundos del feed. |
| updated_utc | datetime (ISO 8601) | Ultima actualizacion disponible en la API; puede estar vacio. |
| latitude | float | Latitud en grados decimales; rango validado [-90, 90]. |
| longitude | float | Longitud en grados decimales; rango validado [-180, 180]. |
| depth_km | float | Profundidad del hipocentro en kilometros; valores negativos se eliminan (dejan vacio). |
| magnitude | float | Magnitud reportada; se recorta a [-1, 10] y se redondea a 0.1. |
| mag_type | string | Tipo de magnitud (mb, mww, etc.); se normaliza a minusculas y "unknown" si falta. |
| event_type | string | Categoria del evento segun USGS (earthquake, landslide, volcanic eruption). |
| place | string | Texto libre con la localizacion relativa; se rellena con "Unknown location" cuando falta. |
| region | string | Ultimo segmento de `place`, usado como region/pais normalizado; "Unknown" si no se pudo derivar. |
| status | string | Estado de revision del evento; se normaliza a minusculas y "unknown" si falta. |
| tsunami | integer | Indicador 0/1 de alerta de tsunami (0 si falta). |
| significance | integer | Puntuacion de importancia calculada por USGS; puede faltar. |
| felt_reports | integer | Numero de reportes "Did You Feel It?"; puede faltar. |
| cdi | float | Community Determined Intensity; puede faltar. |
| mmi | float | Peak Ground Acceleration (Modified Mercalli Intensity); puede faltar. |
| alert | string | Nivel de alerta (green, yellow, orange, red); puede faltar. |
| nst | integer | Numero de estaciones usadas para el calculo; puede faltar. |
| dmin | float | Distancia minima a la estacion mas cercana (grados); puede faltar. |
| rms | float | Error medio cuadratico de la solucion; se conserva como float. |
| gap | float | Azimuthal gap; puede faltar. |
| detail | string | URL del detalle JSON del evento. |
| url | string | URL publica del evento en el portal de USGS. |
| ids | string | Identificadores alternos concatenados; puede estar vacio. |
| sources | string | Redes que contribuyeron al evento; lista separada por comas. |
| types | string | Lista de productos asociados (origin, phase-data, etc.). |
