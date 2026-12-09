-- N08: overlapping_customer_certification
-- Erwarteter SQLSTATE: 23P01. Fehler ist hier das Testergebnis.
-- psql: ON_ERROR_STOP=0, VERBOSITY=verbose; anschließend ROLLBACK ausführen.
BEGIN;
INSERT INTO customer_certifications(id,customer_id,certification_id,certificate_number,issued_at) SELECT -1000000001,customer_id,certification_id,'NEG-OVERLAP-'||id,issued_at FROM customer_certifications WHERE expires_at IS NULL LIMIT 1;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
