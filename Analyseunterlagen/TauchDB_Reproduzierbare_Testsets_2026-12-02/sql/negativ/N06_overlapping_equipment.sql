-- N06: overlapping_equipment
-- Erwarteter SQLSTATE: 23P01. Fehler ist hier das Testergebnis.
-- psql: ON_ERROR_STOP=0, VERBOSITY=verbose; anschließend ROLLBACK ausführen.
BEGIN;
INSERT INTO equipment_allocations(id,equipment_id,start_at,end_at,allocation_type) SELECT -1000000001,equipment_id,start_at,end_at,allocation_type FROM equipment_allocations WHERE status <> 'cancelled' LIMIT 1;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
