-- Erwartung: jeder Test liefert fehler = 0.

SELECT 'booking_exactly_one_target' AS test, COUNT(*) AS fehler FROM bookings WHERE num_nonnulls(session_id,trip_id)<>1;

SELECT 'invoice_exactly_one_source' AS test, COUNT(*) AS fehler FROM invoices WHERE num_nonnulls(booking_id,rental_id)<>1;

SELECT 'invoice_customer_matching' AS test, COUNT(*) AS fehler FROM invoices i LEFT JOIN bookings b ON b.id=i.booking_id LEFT JOIN equipment_rentals r ON r.id=i.rental_id WHERE (i.booking_id IS NOT NULL AND b.customer_id IS DISTINCT FROM i.customer_id) OR (i.rental_id IS NOT NULL AND r.customer_id IS DISTINCT FROM i.customer_id);

SELECT 'alloc_detail_present' AS test, COUNT(*) AS fehler FROM equipment_allocations a WHERE (a.allocation_type='rental' AND NOT EXISTS(SELECT 1 FROM equipment_rentals r WHERE r.allocation_id=a.id)) OR (a.allocation_type='assignment' AND NOT EXISTS(SELECT 1 FROM equipment_assignments x WHERE x.allocation_id=a.id)) OR (a.allocation_type='maintenance' AND NOT EXISTS(SELECT 1 FROM equipment_maintenance m WHERE m.allocation_id=a.id));

SELECT 'overbooked_sessions' AS test, COUNT(*) AS fehler FROM course_sessions s WHERE (SELECT COUNT(*) FROM bookings b WHERE b.session_id=s.id AND b.booking_status<>'cancelled')>s.max_participants;

SELECT 'overbooked_trips' AS test, COUNT(*) AS fehler FROM dive_trips t WHERE (SELECT COUNT(*) FROM bookings b WHERE b.trip_id=t.id AND b.booking_status<>'cancelled')>t.max_participants;

SELECT 'duplicate_active_session_bookings' AS test, COUNT(*) AS fehler FROM (SELECT customer_id, session_id FROM bookings WHERE booking_status<>'cancelled' AND session_id IS NOT NULL GROUP BY 1,2 HAVING COUNT(*)>1) q;

SELECT 'duplicate_active_trip_bookings' AS test, COUNT(*) AS fehler FROM (SELECT customer_id, trip_id FROM bookings WHERE booking_status<>'cancelled' AND trip_id IS NOT NULL GROUP BY 1,2 HAVING COUNT(*)>1) q;

SELECT 'equipment_time_conflicts' AS test, COUNT(*) AS fehler FROM equipment_allocations a JOIN equipment_allocations b ON a.equipment_id=b.equipment_id AND a.id<b.id WHERE a.status<>'cancelled' AND b.status<>'cancelled' AND tstzrange(a.start_at,a.end_at,'[)') && tstzrange(b.start_at,b.end_at,'[)');

SELECT 'instructor_cross_table_conflicts' AS test, COUNT(*) AS fehler FROM course_sessions s JOIN dive_trips t ON t.instructor_id=s.instructor_id WHERE s.status<>'cancelled' AND t.status<>'cancelled' AND tstzrange(s.start_at,s.end_at,'[)') && tstzrange(t.start_at,t.end_at,'[)');

SELECT 'booking_required_cert_missing' AS test, COUNT(*) AS fehler FROM bookings b JOIN course_sessions s ON s.id=b.session_id JOIN courses c ON c.id=s.course_id WHERE b.booking_status<>'cancelled' AND c.required_certification_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customer_certifications cc WHERE cc.customer_id=b.customer_id AND cc.certification_id=c.required_certification_id AND cc.issued_at<=(s.start_at AT TIME ZONE 'Europe/Berlin')::date AND (cc.expires_at IS NULL OR cc.expires_at>=(s.start_at AT TIME ZONE 'Europe/Berlin')::date));

SELECT 'trip_required_cert_missing' AS test, COUNT(*) AS fehler FROM bookings b JOIN dive_trips t ON t.id=b.trip_id JOIN dive_sites d ON d.id=t.site_id WHERE b.booking_status<>'cancelled' AND d.required_certification_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customer_certifications cc WHERE cc.customer_id=b.customer_id AND cc.certification_id=d.required_certification_id AND cc.issued_at<=(t.start_at AT TIME ZONE 'Europe/Berlin')::date AND (cc.expires_at IS NULL OR cc.expires_at>=(t.start_at AT TIME ZONE 'Europe/Berlin')::date));
