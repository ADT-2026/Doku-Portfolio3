-- Testset T12: Datenbank- und Tabellengroessen, Kandidaten fuer Kosteneinschaetzung.
SELECT current_database() AS database,version() AS serverversion,
 current_setting('shared_buffers') AS shared_buffers,
 current_setting('work_mem') AS work_mem,
 pg_size_pretty(pg_database_size(current_database())) AS db_size;
SELECT relname AS table_name,n_live_tup AS geschatzte_zeilen,
 pg_size_pretty(pg_total_relation_size(relid)) AS total_size,
 seq_scan,idx_scan,n_tup_ins,n_tup_upd,n_tup_del
FROM pg_stat_user_tables WHERE schemaname='public'
ORDER BY pg_total_relation_size(relid) DESC;
SELECT s.relname AS table_name,s.indexrelname AS indexname,
 s.idx_scan,s.idx_tup_read,s.idx_tup_fetch,
 pg_size_pretty(pg_relation_size(s.indexrelid)) AS index_size
FROM pg_stat_user_indexes s
WHERE schemaname='public'
ORDER BY pg_relation_size(s.indexrelid) DESC;
-- Achtung: pg_stat Werte sind seit Stats-Reset kumuliert, keine Beweise fuer nutzlose Indizes.
