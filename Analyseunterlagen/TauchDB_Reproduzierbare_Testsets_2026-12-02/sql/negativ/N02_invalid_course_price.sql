-- N02: invalid_course_price
-- Erwarteter SQLSTATE: 23514. Fehler ist hier das Testergebnis.
-- psql: ON_ERROR_STOP=0, VERBOSITY=verbose; anschließend ROLLBACK ausführen.
BEGIN;
INSERT INTO courses(id,name,price,duration_days) VALUES(-1000000001,'Invalid',-1,1);
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
