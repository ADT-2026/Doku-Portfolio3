-- TauchDB / Portfolio 3 – READ-ONLY-Konsistenzprüfung
-- Erwartung für Benchmarkdatensatz vom 02.12.2026: alle gezählten Verstöße = 0.
SELECT
  (SELECT count(*) FROM public.bookings WHERE num_nonnulls(session_id,trip_id)<>1) AS booking_target_violations,
  (SELECT count(*) FROM (
    SELECT customer_id, session_id FROM public.bookings
    WHERE booking_status='confirmed' AND session_id IS NOT NULL
    GROUP BY customer_id,session_id HAVING count(*)>1
  ) x) AS duplicate_active_bookings,
  (SELECT count(*) FROM (
    SELECT session_id,count(*) qty FROM public.bookings
    WHERE booking_status='confirmed' AND session_id IS NOT NULL
    GROUP BY session_id
  ) n JOIN public.course_sessions s ON s.id=n.session_id
    WHERE n.qty>s.max_participants) AS capacity_violations,
  (SELECT count(*) FROM public.invoices i
    JOIN public.bookings b ON b.id=i.booking_id
    WHERE i.customer_id<>b.customer_id) AS invalid_invoice_customer,
  (SELECT count(*) FROM public.equipment_allocations a
    LEFT JOIN public.equipment_rentals r ON r.allocation_id=a.id
    LEFT JOIN public.equipment_maintenance m ON m.allocation_id=a.id
    LEFT JOIN public.equipment_assignments z ON z.allocation_id=a.id
    WHERE (a.allocation_type='rental' AND r.id IS NULL)
       OR (a.allocation_type='maintenance' AND m.id IS NULL)
       OR (a.allocation_type='assignment' AND z.id IS NULL)) AS missing_allocation_details,
  (SELECT count(*) FROM public.equipment_allocations a
    JOIN public.equipment_allocations b
      ON a.equipment_id=b.equipment_id AND a.id<b.id
    WHERE a.status<>'cancelled' AND b.status<>'cancelled'
      AND tstzrange(a.start_at,a.end_at,'[)') &&
          tstzrange(b.start_at,b.end_at,'[)')) AS equipment_overlaps,
  (SELECT count(*) FROM public.course_sessions s
    JOIN public.dive_trips t ON t.instructor_id=s.instructor_id
    WHERE s.status<>'cancelled' AND t.status<>'cancelled'
    AND tstzrange(s.start_at,s.end_at,'[)') &&
        tstzrange(t.start_at,t.end_at,'[)')) AS instructor_cross_conflicts,
  (SELECT count(*) FROM public.bookings b
    JOIN public.course_sessions s ON s.id=b.session_id
    JOIN public.courses c ON c.id=s.course_id
    WHERE b.booking_status<>'cancelled'
      AND c.required_certification_id IS NOT NULL
      AND NOT EXISTS (
        SELECT 1 FROM public.customer_certifications cc
        WHERE cc.customer_id=b.customer_id
          AND cc.certification_id=c.required_certification_id
          AND cc.issued_at<=(s.start_at AT TIME ZONE 'Europe/Berlin')::date
          AND (cc.expires_at IS NULL OR cc.expires_at>=(s.start_at AT TIME ZONE 'Europe/Berlin')::date)
      )) AS missing_course_certification,
  (SELECT count(*) FROM public.bookings b
    JOIN public.course_sessions s ON s.id=b.session_id
    WHERE b.booked_at>s.start_at) AS bookings_after_start,
  pg_size_pretty(pg_database_size(current_database())) AS db_size;
