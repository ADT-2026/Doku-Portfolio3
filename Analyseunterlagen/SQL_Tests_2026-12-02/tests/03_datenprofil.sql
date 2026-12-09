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
