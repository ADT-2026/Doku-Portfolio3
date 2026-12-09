-- N03: invalid_invoice_source
-- Erwarteter SQLSTATE: 23514. Fehler ist hier das Testergebnis.
-- psql: ON_ERROR_STOP=0, VERBOSITY=verbose; anschließend ROLLBACK ausführen.
BEGIN;
INSERT INTO invoices(id,customer_id,invoice_number,total_amount,due_at) VALUES(-1000000001,1,'NEG-INVALID',10,CURRENT_DATE);
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
