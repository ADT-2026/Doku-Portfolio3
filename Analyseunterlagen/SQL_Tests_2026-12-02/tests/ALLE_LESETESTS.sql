-- TauchDB: alle Lesetests, Standardprofil 29.462 Zeilen.
-- Ziel: tauchdb_portfolio3_standard_29k_20261202.
-- Enthält keine Schemaanlage, Negativtests oder dauerhaften Änderungen.
SET TIME ZONE 'Europe/Berlin';
BEGIN READ ONLY;

-- === 01_tabellenzahlen.sql ===

SELECT 'certifications' AS tabelle, 4 AS erwartet, count(*) AS vorhanden FROM certifications
UNION ALL
SELECT 'customers' AS tabelle, 5000 AS erwartet, count(*) AS vorhanden FROM customers
UNION ALL
SELECT 'instructors' AS tabelle, 80 AS erwartet, count(*) AS vorhanden FROM instructors
UNION ALL
SELECT 'customer_certifications' AS tabelle, 5500 AS erwartet, count(*) AS vorhanden FROM customer_certifications
UNION ALL
SELECT 'instructor_certifications' AS tabelle, 80 AS erwartet, count(*) AS vorhanden FROM instructor_certifications
UNION ALL
SELECT 'courses' AS tabelle, 6 AS erwartet, count(*) AS vorhanden FROM courses
UNION ALL
SELECT 'dive_sites' AS tabelle, 5 AS erwartet, count(*) AS vorhanden FROM dive_sites
UNION ALL
SELECT 'course_sessions' AS tabelle, 300 AS erwartet, count(*) AS vorhanden FROM course_sessions
UNION ALL
SELECT 'dive_trips' AS tabelle, 100 AS erwartet, count(*) AS vorhanden FROM dive_trips
UNION ALL
SELECT 'bookings' AS tabelle, 4401 AS erwartet, count(*) AS vorhanden FROM bookings
UNION ALL
SELECT 'equipment' AS tabelle, 1000 AS erwartet, count(*) AS vorhanden FROM equipment
UNION ALL
SELECT 'equipment_allocations' AS tabelle, 3818 AS erwartet, count(*) AS vorhanden FROM equipment_allocations
UNION ALL
SELECT 'equipment_rentals' AS tabelle, 2429 AS erwartet, count(*) AS vorhanden FROM equipment_rentals
UNION ALL
SELECT 'equipment_assignments' AS tabelle, 389 AS erwartet, count(*) AS vorhanden FROM equipment_assignments
UNION ALL
SELECT 'equipment_maintenance' AS tabelle, 1000 AS erwartet, count(*) AS vorhanden FROM equipment_maintenance
UNION ALL
SELECT 'invoices' AS tabelle, 5350 AS erwartet, count(*) AS vorhanden FROM invoices;


-- === 02_integritaet.sql ===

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


-- === 03_datenprofil.sql ===

-- Profilbefunde aus dem Analysepaket nachmessen.
-- Diese Kennzahlen sind Diagnosen; ein Wert > 0 ist nicht automatisch ein Constraintfehler.
SELECT 'kunden' AS merkmal, count(*) AS wert FROM customers;
SELECT 'buchungen', count(*) FROM bookings;
SELECT 'veranstaltungen', (SELECT count(*) FROM course_sessions) + (SELECT count(*) FROM dive_trips);
SELECT 'lehrer_gesamt', count(*) FROM instructors;
SELECT 'lehrer_mit_veranstaltung', count(*) FROM (
    SELECT instructor_id FROM course_sessions
    UNION
    SELECT instructor_id FROM dive_trips
) AS genutzte_lehrer;
SELECT 'ausgemusterte_geraete', count(*) FROM equipment WHERE retired_at IS NOT NULL;
SELECT 'defekte_geraete_mit_historischer_belegung', count(*) FROM equipment e
WHERE e.condition = 'defective'
  AND EXISTS (SELECT 1 FROM equipment_allocations a WHERE a.equipment_id = e.id);
SELECT 'buchungen_vor_kundenerstellung', count(*) FROM bookings b
JOIN customers c ON c.id = b.customer_id WHERE b.booked_at < c.created_at;
SELECT 'geplante_veranstaltungen_vor_snapshot', count(*) FROM (
    SELECT start_at FROM course_sessions WHERE status = 'planned'
    UNION ALL
    SELECT start_at FROM dive_trips WHERE status = 'planned'
) AS termine WHERE start_at < TIMESTAMPTZ '2026-11-22 00:00+01';


-- === 04_indexinventar.sql ===

-- Alle vorhandenen Indizes, Definitionen und tatsächlich belegter Speicher.
SELECT p.tablename, p.indexname, p.indexdef,
       pg_relation_size((quote_ident(p.schemaname) || '.' || quote_ident(p.indexname))::regclass) AS bytes
FROM pg_indexes p
WHERE p.schemaname = 'public'
ORDER BY p.tablename, p.indexname;

-- Die im Bericht genannten beiden Paare: gleicher Schlüssel, je ein UNIQUE-Index.
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN ('invoices_booking_id_key', 'invoices_booking_id_idx',
                    'invoices_rental_id_key', 'invoices_rental_id_idx')
ORDER BY indexname;

-- Bestandsaufnahme: Original-Constraints, Trigger und RLS bleiben aktiv.
SELECT conrelid::regclass AS tabelle, contype, count(*) AS anzahl
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
GROUP BY conrelid, contype ORDER BY conrelid::regclass::text, contype;
SELECT tgrelid::regclass AS tabelle, tgname, tgenabled
FROM pg_trigger
WHERE NOT tgisinternal AND tgrelid IN (
    SELECT oid FROM pg_class WHERE relnamespace = 'public'::regnamespace
) ORDER BY tgrelid::regclass::text, tgname;
SELECT relname, relrowsecurity FROM pg_class
WHERE relnamespace = 'public'::regnamespace AND relkind = 'r' ORDER BY relname;


-- === 05_workload.sql ===

-- Q1: customer_history
SELECT id,customer_id,booked_at,booking_status FROM bookings
             WHERE customer_id=1058 ORDER BY booked_at DESC,id DESC LIMIT 50;

-- Q2: upcoming_sessions_capacity
SELECT s.id,s.start_at,s.max_participants,count(b.id) AS occupancy
             FROM course_sessions s LEFT JOIN bookings b ON b.session_id=s.id AND b.booking_status='confirmed'
             WHERE s.status='planned' AND s.start_at>='2026-11-22' AND s.start_at<'2027-11-22'
             GROUP BY s.id ORDER BY s.start_at,s.id LIMIT 50;

-- Q3: available_equipment
SELECT e.id,e.equipment_type FROM equipment e
             WHERE e.equipment_type='Atemregler' AND e.retired_at IS NULL AND e.condition<>'defective'
               AND NOT EXISTS (SELECT 1 FROM equipment_allocations a
                  WHERE a.equipment_id=e.id AND a.status<>'cancelled'
                  AND tstzrange(a.start_at,a.end_at,'[)') && tstzrange('2026-11-22 10:00+01'::timestamptz,'2026-11-23 10:00+01'::timestamptz,'[)'))
             ORDER BY e.id LIMIT 50;

-- Q4: unpaid_overdue_invoices
SELECT id,customer_id,due_at,total_amount FROM invoices
             WHERE paid_at IS NULL AND due_at < '2026-11-22' ORDER BY due_at,id LIMIT 100;

-- Q5: monthly_revenue
SELECT date_trunc('month',issued_at::timestamp)::date AS month,
             count(*) AS invoices,sum(total_amount) AS gross FROM invoices
             WHERE issued_at>='2025-01-01' AND issued_at<'2029-01-01'
             GROUP BY 1 ORDER BY 1;

-- Q6: instructor_schedule
SELECT id,instructor_id,start_at,end_at,status FROM course_sessions
             WHERE instructor_id=1 AND start_at>='2025-01-01' ORDER BY start_at,id LIMIT 100;

-- Q7: equipment_allocation_overlap
SELECT id,equipment_id,start_at,end_at FROM equipment_allocations
             WHERE equipment_id=10 AND status<>'cancelled'
             AND tstzrange(start_at,end_at,'[)') && tstzrange('2026-11-22 08:00+01'::timestamptz,'2026-11-29 08:00+01'::timestamptz,'[)')
             ORDER BY start_at,id LIMIT 100;


-- === 06_ausfuehrungsplaene.sql ===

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


-- === 09_geraetekonflikt_mit_treffer.sql ===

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

ROLLBACK;
