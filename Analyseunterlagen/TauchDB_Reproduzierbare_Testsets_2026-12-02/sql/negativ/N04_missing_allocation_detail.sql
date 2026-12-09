-- N04: missing_allocation_detail
-- Erwarteter SQLSTATE: 23514. Fehler ist hier das Testergebnis.
-- psql: ON_ERROR_STOP=0, VERBOSITY=verbose; anschließend ROLLBACK ausführen.
BEGIN;
INSERT INTO equipment_allocations(id,equipment_id,start_at,end_at,allocation_type) SELECT -1000000001,id,'2049-01-01'::timestamptz,'2049-01-02'::timestamptz,'rental' FROM equipment LIMIT 1;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
