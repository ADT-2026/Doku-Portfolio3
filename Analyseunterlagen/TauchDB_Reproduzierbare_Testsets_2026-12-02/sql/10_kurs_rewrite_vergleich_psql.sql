-- Testset T10 (manuell): fuer psql, reproduzierbar auf jeder Generator-Testdatenbank.
-- Parameter aus aktuellen Daten statt aus festen DB-IDs ziehen.
\pset pager off
SELECT min(start_at) AS from_ts,
       min(start_at) + INTERVAL '180 days' AS to_ts
FROM public.course_sessions WHERE status='planned'
\gset
\echo KURS: Original, JOIN und COUNT vor LIMIT
EXPLAIN (ANALYZE, BUFFERS)
SELECT s.id,s.start_at,s.max_participants,count(b.id) AS occupied
FROM public.course_sessions s LEFT JOIN public.bookings b
 ON b.session_id=s.id AND b.booking_status='confirmed'
WHERE s.status='planned' AND s.start_at >= :'from_ts'::timestamptz
 AND s.start_at < :'to_ts'::timestamptz
GROUP BY s.id ORDER BY s.start_at,s.id LIMIT 50;
\echo KURS: zuerst 50 Termine bestimmen, danach Buchungen zaehlen
EXPLAIN (ANALYZE, BUFFERS)
WITH selected AS MATERIALIZED (
 SELECT id,start_at,max_participants FROM public.course_sessions
 WHERE status='planned' AND start_at >= :'from_ts'::timestamptz
 AND start_at < :'to_ts'::timestamptz
 ORDER BY start_at,id LIMIT 50
)
SELECT s.id,s.start_at,s.max_participants,count(b.id) AS occupied
FROM selected s LEFT JOIN public.bookings b
 ON b.session_id=s.id AND b.booking_status='confirmed'
GROUP BY s.id,s.start_at,s.max_participants ORDER BY s.start_at,s.id;
-- Das Runner-Skript ermittelt die Zeilen- und Hash-Gleichheit automatisch.
