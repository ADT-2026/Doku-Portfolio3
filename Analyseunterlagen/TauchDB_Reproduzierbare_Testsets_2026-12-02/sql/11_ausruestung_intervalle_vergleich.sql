-- Testset T10 (manuelle, lesende Aequivalenzpruefung):
-- [start,end)-Intervalle, nur aktive Belegungen. 
WITH probe AS (
  SELECT a.start_at + interval '1 minute' AS lo,
    LEAST(a.end_at,a.start_at + interval '1 hour') AS hi,
    e.equipment_type AS equipment_type
  FROM public.equipment_allocations a
  JOIN public.equipment e ON e.id=a.equipment_id
  WHERE a.status<>'cancelled' AND e.condition<>'defective' AND e.retired_at IS NULL
  ORDER BY a.start_at,a.id LIMIT 1
), range_ids AS (
  SELECT e.id FROM public.equipment e CROSS JOIN probe p
  WHERE e.equipment_type=p.equipment_type AND e.retired_at IS NULL
    AND e.condition<>'defective' AND NOT EXISTS (
      SELECT 1 FROM public.equipment_allocations a WHERE a.equipment_id=e.id
      AND a.status<>'cancelled'
      AND tstzrange(a.start_at,a.end_at,'[)') && tstzrange(p.lo,p.hi,'[)')
    )
), scalar_ids AS (
  SELECT e.id FROM public.equipment e CROSS JOIN probe p
  WHERE e.equipment_type=p.equipment_type AND e.retired_at IS NULL
    AND e.condition<>'defective' AND NOT EXISTS (
      SELECT 1 FROM public.equipment_allocations a WHERE a.equipment_id=e.id
      AND a.status<>'cancelled' AND a.start_at < p.hi AND a.end_at > p.lo
    )
)
SELECT (SELECT count(*) FROM range_ids) AS range_anzahl,
  (SELECT count(*) FROM scalar_ids) AS skalar_anzahl,
  (SELECT count(*) FROM ((SELECT * FROM range_ids EXCEPT SELECT * FROM scalar_ids)
    UNION ALL (SELECT * FROM scalar_ids EXCEPT SELECT * FROM range_ids)) diff) AS abweichungen;
-- Erwartet: abweichungen=0. Laufzeitmessungen: scripts/extra_bench.py.
