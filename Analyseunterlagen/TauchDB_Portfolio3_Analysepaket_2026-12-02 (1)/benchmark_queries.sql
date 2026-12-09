-- TauchDB / Portfolio 3 – Nachvollziehbare READ-ONLY-Performanceabfragen
-- Datum: 2026-12-02 | PostgreSQL 17.12 | Serverprojekt dmnfppjwgwxyiyjaxpqv
-- Hier werden bewusst KEINE Indizes oder Daten geändert.
-- EXPLAIN ANALYZE misst die serverseitige Ausführung, ohne Client/Netzwerk-Latenz.
-- Um die Ergebnisse zu wiederholen, nach Bulk-Imports ANALYZE der betroffenen Tabellen durchführen.

-- A: Ursprüngliche Liste der nächsten 50 Kurstermine
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT s.id,s.start_at,s.max_participants,count(b.id) AS occupied
FROM public.course_sessions s
LEFT JOIN public.bookings b ON b.session_id=s.id AND b.booking_status='confirmed'
WHERE s.status='planned' AND s.start_at BETWEEN '2027-01-01' AND '2027-06-01'
GROUP BY s.id ORDER BY s.start_at,s.id LIMIT 50;

-- B: Semantisch äquivalente Variante: erst 50 Kurstermine, dann Buchungen
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
WITH selected AS MATERIALIZED (
  SELECT id,start_at,max_participants FROM public.course_sessions
  WHERE status='planned' AND start_at BETWEEN '2027-01-01' AND '2027-06-01'
  ORDER BY start_at,id LIMIT 50
)
SELECT s.id,s.start_at,s.max_participants,count(b.id) AS occupied
FROM selected s
LEFT JOIN public.bookings b ON b.session_id=s.id AND b.booking_status='confirmed'
GROUP BY s.id,s.start_at,s.max_participants ORDER BY s.start_at,s.id;

-- C: Kundenhistorie mit allen Status – verwendet ohne neuen Index Sequential Scan
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT id,customer_id,booked_at,booking_status FROM public.bookings
WHERE customer_id=29 ORDER BY booked_at DESC,id DESC LIMIT 50;

-- D: Nur bestätigte Kundenbuchungen – nutzt bereits partiellen Originalindex
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT id,customer_id,booked_at,booking_status FROM public.bookings
WHERE customer_id=29 AND booking_status='confirmed'
ORDER BY booked_at DESC,id DESC LIMIT 50;

-- E: Ausrüstung mit GiST-kompatiblem Range-Prädikat
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT count(*) AS free_equipment FROM public.equipment e
WHERE e.equipment_type='regulator' AND e.retired_at IS NULL
AND NOT EXISTS (
 SELECT 1 FROM public.equipment_allocations a
 WHERE a.equipment_id=e.id AND a.status<>'cancelled'
   AND tstzrange(a.start_at,a.end_at,'[)') &&
       tstzrange('2027-01-07 10:00+01'::timestamptz,
                 '2027-01-07 11:00+01'::timestamptz,'[)')
);

-- F: Gleichwertige skalare Intervallbedingungen
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT count(*) AS free_equipment FROM public.equipment e
WHERE e.equipment_type='regulator' AND e.retired_at IS NULL
AND NOT EXISTS (
 SELECT 1 FROM public.equipment_allocations a
 WHERE a.equipment_id=e.id AND a.status<>'cancelled'
   AND a.start_at<'2027-01-07 11:00+01'::timestamptz
   AND a.end_at>'2027-01-07 10:00+01'::timestamptz
);

-- G: Monatliche Rechnungsaggregation (nahezu vollständiger Tabellenscan)
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT date_trunc('month',issued_at::timestamp) AS month_bucket,
       sum(total_amount) AS gross_total, count(*) AS invoices_count
FROM public.invoices GROUP BY 1 ORDER BY 1;

-- Experimenteller Index nur in einem isolierten Testprojekt (NICHT in dieser Datei angelegt):
-- CREATE INDEX idx_bench_history_large ON public.bookings(customer_id,booked_at DESC,id DESC);
-- Danach erneut Abfrage C messen. Anschließend wieder entfernen:
-- DROP INDEX public.idx_bench_history_large;
-- Für Änderungen an Supabase-Schema das Migrationsverfahren benutzen.
