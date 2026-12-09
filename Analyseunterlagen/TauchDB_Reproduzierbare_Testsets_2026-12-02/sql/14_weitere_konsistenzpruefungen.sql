-- Ergaenzende Pruefungen aus dem gehosteten PostgreSQL-Lasttest.
-- Erwartung: count(*) = 0 je Zeile, sofern fachliche Regeln im Datensatz gelten.
SELECT 'booked_after_start' AS test, count(*) AS fehler
FROM public.bookings b
LEFT JOIN public.course_sessions s ON s.id=b.session_id
LEFT JOIN public.dive_trips t ON t.id=b.trip_id
WHERE b.booked_at > COALESCE(s.start_at,t.start_at);

SELECT 'invoice_customer_mismatch' AS test, count(*) AS fehler
FROM public.invoices i JOIN public.bookings b ON b.id=i.booking_id
WHERE i.customer_id<>b.customer_id;

SELECT 'allocation_overlap' AS test, count(*) AS fehler
FROM public.equipment_allocations a JOIN public.equipment_allocations b
 ON a.equipment_id=b.equipment_id AND a.id<b.id
WHERE a.status<>'cancelled' AND b.status<>'cancelled'
AND tstzrange(a.start_at,a.end_at,'[)') && tstzrange(b.start_at,b.end_at,'[)');

SELECT 'invoice_dates' AS test, count(*) AS fehler FROM public.invoices
WHERE due_at<issued_at OR (paid_at IS NOT NULL AND paid_at::date<issued_at);
-- Datenqualitaetsdiagnosen (NICHT pauschal Fehler):
SELECT 'booking_before_customer_created' AS diagnostic, count(*) AS findings
FROM public.bookings b JOIN public.customers c ON b.customer_id=c.id
WHERE b.booked_at<c.created_at;
SELECT 'instructors_without_events' AS diagnostic,count(*) AS findings
FROM public.instructors i WHERE NOT EXISTS (SELECT 1 FROM course_sessions s WHERE s.instructor_id=i.id)
 AND NOT EXISTS (SELECT 1 FROM dive_trips t WHERE t.instructor_id=i.id);
