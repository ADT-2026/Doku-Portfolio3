-- N09: instructor_cross_type_overlap
-- Erwarteter SQLSTATE: 23P01. Fehler ist hier das Testergebnis.
-- psql: ON_ERROR_STOP=0, VERBOSITY=verbose; anschließend ROLLBACK ausführen.
BEGIN;
INSERT INTO dive_trips(id,site_id,instructor_id,start_at,end_at,max_participants,price,status) SELECT -1000000001,1,instructor_id,start_at,end_at,5,10,'planned' FROM course_sessions WHERE status <> 'cancelled' LIMIT 1;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
