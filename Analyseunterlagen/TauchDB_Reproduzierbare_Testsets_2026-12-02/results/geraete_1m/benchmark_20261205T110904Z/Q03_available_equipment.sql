SELECT e.id,e.equipment_type FROM equipment e
             WHERE e.equipment_type=%s AND e.retired_at IS NULL AND e.condition<>'defective'
               AND NOT EXISTS (SELECT 1 FROM equipment_allocations a
                  WHERE a.equipment_id=e.id AND a.status<>'cancelled'
                  AND tstzrange(a.start_at,a.end_at,'[)') && tstzrange(%s::timestamptz,%s::timestamptz,'[)'))
             ORDER BY e.id LIMIT 50;
