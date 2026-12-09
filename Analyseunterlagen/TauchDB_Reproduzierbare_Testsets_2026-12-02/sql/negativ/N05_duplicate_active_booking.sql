-- N05: duplicate_active_booking
-- Erwarteter SQLSTATE: 23505. Fehler ist hier das Testergebnis.
-- psql: ON_ERROR_STOP=0, VERBOSITY=verbose; anschließend ROLLBACK ausführen.
BEGIN;
INSERT INTO bookings(id,customer_id,session_id,booking_status) SELECT -1000000001,b.customer_id,b.session_id,'confirmed' FROM bookings b JOIN course_sessions s ON s.id=b.session_id WHERE b.booking_status='confirmed' AND (SELECT COUNT(*) FROM bookings x WHERE x.session_id=s.id AND x.booking_status='confirmed') < s.max_participants LIMIT 1;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
