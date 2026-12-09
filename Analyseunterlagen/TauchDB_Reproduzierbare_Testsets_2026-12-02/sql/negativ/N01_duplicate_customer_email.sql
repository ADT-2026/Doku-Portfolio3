-- N01: duplicate_customer_email
-- Erwarteter SQLSTATE: 23505. Fehler ist hier das Testergebnis.
-- psql: ON_ERROR_STOP=0, VERBOSITY=verbose; anschließend ROLLBACK ausführen.
BEGIN;
INSERT INTO customers(id,first_name,last_name,email) SELECT -1000000001,'X','Y',upper(email) FROM customers LIMIT 1;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
