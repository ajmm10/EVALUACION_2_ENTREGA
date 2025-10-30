-- 1. Conteo total de eventos cargados
SELECT COUNT(*) AS total_events FROM events;

-- 2. Validar rango de magnitudes [-1,10]
SELECT MIN(magnitude) AS min_mag, MAX(magnitude) AS max_mag FROM events;

-- 3. Verificar que no existan tiempos futuros respecto a la fecha actual
SELECT COUNT(*) AS future_events
FROM events
WHERE datetime(time_utc) > datetime('now');

-- 4. Eventos con alerta de tsunami
SELECT tsunami, COUNT(*) AS total
FROM events
GROUP BY tsunami
ORDER BY tsunami DESC;

-- 5. Top 10 regiones con mayor numero de eventos
SELECT l.region, COUNT(*) AS total
FROM events e
JOIN locations l ON e.location_id = l.location_id
GROUP BY l.region
ORDER BY total DESC
LIMIT 10;

-- 6. Eventos sin fuentes asociadas (esperado 0)
SELECT COUNT(*) AS events_without_sources
FROM events e
LEFT JOIN event_sources es ON e.event_id = es.event_id
WHERE es.event_id IS NULL;

-- 7. Magnitud promedio por tipo de magnitud
SELECT mag_type_code, ROUND(AVG(magnitude), 2) AS avg_magnitude, COUNT(*) AS eventos
FROM events
GROUP BY mag_type_code
ORDER BY eventos DESC;
