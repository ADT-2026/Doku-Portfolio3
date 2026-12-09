-- N07: invoice_wrong_customer
-- Erwarteter SQLSTATE: 23514. Fehler ist hier das Testergebnis.
-- psql: ON_ERROR_STOP=0, VERBOSITY=verbose; anschließend ROLLBACK ausführen.
BEGIN;
UPDATE invoices SET customer_id = CASE WHEN customer_id=1 THEN 2 ELSE 1 END WHERE id=(SELECT min(id) FROM invoices);
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
