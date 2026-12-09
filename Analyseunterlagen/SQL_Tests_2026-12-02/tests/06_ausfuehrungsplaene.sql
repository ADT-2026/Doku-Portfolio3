-- Q1
EXPLAIN (ANALYZE, BUFFERS) SELECT id,customer_id,booked_at,booking_status FROM bookings
             WHERE customer_id=1058 ORDER BY booked_at DESC,id DESC LIMIT 50;

-- Q2
EXPLAIN (ANALYZE, BUFFERS) SELECT s.id,s.start_at,s.max_participants,count(b.id) AS occupancy
             FROM course_sessions s LEFT JOIN bookings b ON b.session_id=s.id AND b.booking_status='confirmed'
             WHERE s.status='planned' AND s.start_at>='2026-11-22' AND s.start_at<'2027-11-22'
             GROUP BY s.id ORDER BY s.start_at,s.id LIMIT 50;

-- Q3
EXPLAIN (ANALYZE, BUFFERS) SELECT e.id,e.equipment_type FROM equipment e
             WHERE e.equipment_type='Atemregler' AND e.retired_at IS NULL AND e.condition<>'defective'
               AND NOT EXISTS (SELECT 1 FROM equipment_allocations a
                  WHERE a.equipment_id=e.id AND a.status<>'cancelled'
                  AND tstzrange(a.start_at,a.end_at,'[)') && tstzrange('2026-11-22 10:00+01'::timestamptz,'2026-11-23 10:00+01'::timestamptz,'[)'))
             ORDER BY e.id LIMIT 50;

-- Q4
EXPLAIN (ANALYZE, BUFFERS) SELECT id,customer_id,due_at,total_amount FROM invoices
             WHERE paid_at IS NULL AND due_at < '2026-11-22' ORDER BY due_at,id LIMIT 100;

-- Q5
EXPLAIN (ANALYZE, BUFFERS) SELECT date_trunc('month',issued_at::timestamp)::date AS month,
             count(*) AS invoices,sum(total_amount) AS gross FROM invoices
             WHERE issued_at>='2025-01-01' AND issued_at<'2029-01-01'
             GROUP BY 1 ORDER BY 1;

-- Q6
EXPLAIN (ANALYZE, BUFFERS) SELECT id,instructor_id,start_at,end_at,status FROM course_sessions
             WHERE instructor_id=1 AND start_at>='2025-01-01' ORDER BY start_at,id LIMIT 100;

-- Q7
EXPLAIN (ANALYZE, BUFFERS) SELECT id,equipment_id,start_at,end_at FROM equipment_allocations
             WHERE equipment_id=10 AND status<>'cancelled'
             AND tstzrange(start_at,end_at,'[)') && tstzrange('2026-11-22 08:00+01'::timestamptz,'2026-11-29 08:00+01'::timestamptz,'[)')
             ORDER BY start_at,id LIMIT 100;
