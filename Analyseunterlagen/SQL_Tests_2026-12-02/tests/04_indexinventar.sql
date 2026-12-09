-- Alle vorhandenen Indizes, Definitionen und tatsächlich belegter Speicher.
SELECT p.tablename, p.indexname, p.indexdef,
       pg_relation_size((quote_ident(p.schemaname) || '.' || quote_ident(p.indexname))::regclass) AS bytes
FROM pg_indexes p
WHERE p.schemaname = 'public'
ORDER BY p.tablename, p.indexname;

-- Die im Bericht genannten beiden Paare: gleicher Schlüssel, je ein UNIQUE-Index.
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN ('invoices_booking_id_key', 'invoices_booking_id_idx',
                    'invoices_rental_id_key', 'invoices_rental_id_idx')
ORDER BY indexname;

-- Bestandsaufnahme: Original-Constraints, Trigger und RLS bleiben aktiv.
SELECT conrelid::regclass AS tabelle, contype, count(*) AS anzahl
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
GROUP BY conrelid, contype ORDER BY conrelid::regclass::text, contype;
SELECT tgrelid::regclass AS tabelle, tgname, tgenabled
FROM pg_trigger
WHERE NOT tgisinternal AND tgrelid IN (
    SELECT oid FROM pg_class WHERE relnamespace = 'public'::regnamespace
) ORDER BY tgrelid::regclass::text, tgname;
SELECT relname, relrowsecurity FROM pg_class
WHERE relnamespace = 'public'::regnamespace AND relkind = 'r' ORDER BY relname;
