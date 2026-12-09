-- Testset T07/T12: Indexinventar ohne Schemaaenderung.
SELECT p.tablename,p.indexname,pg_size_pretty(pg_relation_size(
  (quote_ident(p.schemaname)||'.'||quote_ident(p.indexname))::regclass)) AS groesse,
  p.indexdef
FROM pg_indexes p WHERE p.schemaname='public' AND p.tablename IN ('invoices','bookings')
ORDER BY p.tablename,p.indexname;
-- Im Originalschema doppelt: einzelne B-Tree-Zugriffsindizes auf Rechnungs-FK-Spalten
-- trotz bereits vorhandener UNIQUE-Indizes mit gleichem Schluessel.
SELECT indexname, indexdef FROM pg_indexes WHERE schemaname='public'
AND indexname IN ('invoices_booking_id_idx','invoices_booking_id_key',
                  'invoices_rental_id_idx','invoices_rental_id_key')
ORDER BY indexname;
-- NICHT automatisch loeschen: Nutzung ueber pg_stat_user_indexes + Plan pruefen.
