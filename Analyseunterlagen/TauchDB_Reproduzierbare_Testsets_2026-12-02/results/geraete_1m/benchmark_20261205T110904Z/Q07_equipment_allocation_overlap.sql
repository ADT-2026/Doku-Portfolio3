SELECT id,equipment_id,start_at,end_at FROM equipment_allocations
             WHERE equipment_id=%s AND status<>'cancelled'
             AND tstzrange(start_at,end_at,'[)') && tstzrange(%s::timestamptz,%s::timestamptz,'[)')
             ORDER BY start_at,id LIMIT 100;
