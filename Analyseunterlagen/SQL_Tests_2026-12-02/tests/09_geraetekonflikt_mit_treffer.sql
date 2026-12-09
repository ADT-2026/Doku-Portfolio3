-- Ergänzt Q7 um einen Zeitraum mit bekannter Belegung.
SELECT id, equipment_id, start_at, end_at FROM equipment_allocations
WHERE equipment_id = 1 AND status <> 'cancelled'
  AND tstzrange(start_at, end_at, '[)')
      && tstzrange('2025-01-09 09:00:00+00'::timestamptz, '2025-01-09 17:00:00+00'::timestamptz, '[)')
ORDER BY start_at, id LIMIT 100;

EXPLAIN (ANALYZE, BUFFERS) SELECT id, equipment_id, start_at, end_at FROM equipment_allocations
WHERE equipment_id = 1 AND status <> 'cancelled'
  AND tstzrange(start_at, end_at, '[)')
      && tstzrange('2025-01-09 09:00:00+00'::timestamptz, '2025-01-09 17:00:00+00'::timestamptz, '[)')
ORDER BY start_at, id LIMIT 100;
