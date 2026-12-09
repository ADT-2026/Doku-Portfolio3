"""Lokale Warmcache-A/B/A-Messung aller drei Indexkandidaten (nur Rollbacks).

Ergaenzt die unveraenderten Clientbenchmarks um wiederholte Enginezeiten.
Aufruf im Compose-Runner: python scripts/indexanalyse.py --profile standard_29k
"""
import argparse
import hashlib
import json
import statistics
import time
from datetime import datetime, timezone

from pg_benchmark_original import choose_queries, percentile
from suite import OUT, PROFILES, check_counts, counts, require_local, save


def signature(conn, query, params):
    rows = conn.execute(query, params).fetchall()
    return {'rows': len(rows), 'sha256': hashlib.sha256(repr(rows).encode()).hexdigest()}


def measure(conn, query, params, reps, warmup):
    samples = []
    with conn.cursor() as cur:
        for i in range(warmup + reps):
            cur.execute('EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) ' + query, params)
            plan = cur.fetchone()[0][0]
            if i >= warmup:
                samples.append({'execution_ms': plan['Execution Time'],
                                'planning_ms': plan['Planning Time'],
                                'shared_hit_blocks': plan['Plan'].get('Shared Hit Blocks', 0),
                                'shared_read_blocks': plan['Plan'].get('Shared Read Blocks', 0)})
    values = [x['execution_ms'] for x in samples]
    return {'n': reps, 'warmup': warmup, 'median_ms': statistics.median(values),
            'p95_ms': percentile(values, .95), 'samples': samples, 'last_plan': plan,
            'result': signature(conn, query, params)}


def inventory(conn):
    rows = conn.execute("""SELECT p.tablename, p.indexname, p.indexdef,
        pg_relation_size(i.indexrelid) AS bytes,
        ARRAY(SELECT conname FROM pg_constraint WHERE conindid=i.indexrelid) AS constraints
        FROM pg_indexes p JOIN pg_class c ON c.oid=(quote_ident(p.schemaname)||'.'||quote_ident(p.indexname))::regclass
        JOIN pg_index i ON i.indexrelid=c.oid
        WHERE p.schemaname='public' ORDER BY p.tablename,p.indexname""").fetchall()
    return [dict(zip(('table','name','definition','bytes','constraints'), row)) for row in rows]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--profile', required=True, choices=PROFILES)
    parser.add_argument('--rounds', type=int, default=3)
    parser.add_argument('--reps', type=int, default=30)
    parser.add_argument('--warmup', type=int, default=5)
    args = parser.parse_args()
    if args.rounds < 1 or args.reps < 5 or args.warmup < 1:
        parser.error('Mindestens eine Reihe, fuenf Messungen und ein Warmup erforderlich')
    base = OUT / args.profile
    manifest = json.loads((base / 'data/manifest.json').read_text())
    with require_local() as conn:
        # Einheitliche Custom Plans; keine Umstellung auf Generic Plans nach fuenf Aufrufen.
        conn.prepare_threshold = None
        conn.execute('SET statement_timeout = 120000')
        before_counts = check_counts(conn, manifest)
        before_indexes = inventory(conn)
        queries = choose_queries(conn, '2026-11-22')
        result = {'tested_at_utc': datetime.now(timezone.utc).isoformat(),
                  'profile': args.profile, 'settings': vars(args),
                  'measurement': 'PostgreSQL EXPLAIN Execution Time; custom plans; no commit latency',
                  'database_settings': dict(conn.execute("""SELECT name,setting FROM pg_settings
                    WHERE name IN ('server_version','shared_buffers','work_mem','max_connections','jit')""").fetchall()),
                  'table_counts': before_counts, 'indexes_before': before_indexes,
                  'experiments': {}, 'drop_probes': {}}
        candidates = {
            'customer_history': 'CREATE INDEX ix_analysis_history ON bookings (customer_id,booked_at DESC,id DESC)',
            'upcoming_sessions_capacity': "CREATE INDEX ix_analysis_sessions ON course_sessions (start_at,id) WHERE status='planned'",
            'unpaid_overdue_invoices': 'CREATE INDEX ix_analysis_unpaid ON invoices (due_at,id) WHERE paid_at IS NULL',
        }
        for name, ddl in candidates.items():
            query = next(q for q in queries if q.name == name)
            rounds = []
            for r in range(args.rounds):
                a1 = measure(conn, query.sql, query.params, args.reps, args.warmup)
                try:
                    conn.execute('BEGIN')
                    started = time.perf_counter()
                    conn.execute(ddl)
                    build_ms = (time.perf_counter() - started) * 1000
                    index_bytes = conn.execute('SELECT pg_relation_size(%s::regclass)', (ddl.split()[2],)).fetchone()[0]
                    b = measure(conn, query.sql, query.params, args.reps, args.warmup)
                finally:
                    conn.execute('ROLLBACK')
                a2 = measure(conn, query.sql, query.params, args.reps, args.warmup)
                assert a1['result'] == b['result'] == a2['result'], name
                rounds.append({'round': r+1, 'A1': a1, 'B': b, 'A2': a2,
                               'index_bytes': index_bytes, 'build_ms': build_ms})
            medians = {v: statistics.median(row[v]['median_ms'] for row in rounds) for v in ('A1','B','A2')}
            result['experiments'][name] = {'ddl': ddl, 'query': query.sql, 'params': query.params,
                'rounds': rounds, 'median_ms': medians,
                'factor_conservative': min(medians['A1'], medians['A2']) / max(.000001, medians['B']),
                'results_identical': True}
            print(name, medians, flush=True)
        history = queries[0]
        active = history.sql.replace('WHERE customer_id=%s', "WHERE customer_id=%s AND booking_status<>'cancelled'")
        result['active_history_existing_indexes'] = measure(conn, active, history.params, args.reps, args.warmup)
        allocation = conn.execute("""SELECT equipment_id,start_at,end_at FROM equipment_allocations
            WHERE status<>'cancelled' ORDER BY id LIMIT 1""").fetchone()
        result['positive_overlap'] = measure(conn, queries[6].sql, allocation, args.reps, args.warmup)
        assert result['positive_overlap']['result']['rows'] > 0
        signatures = {q.name: signature(conn, q.sql, q.params) for q in queries}
        probes = {
            'invoice_duplicates': ['invoices_booking_id_idx','invoices_rental_id_idx'],
            'detail_composites': [table+'_allocation_id_allocation_type_key' for table in
                                  ('equipment_rentals','equipment_assignments','equipment_maintenance')],
        }
        for name, indexes in probes.items():
            try:
                conn.execute('BEGIN')
                for index in indexes:
                    # Indexnamen ausschliesslich aus den obigen festen Listen.
                    conn.execute('DROP INDEX public.' + index)
                assert signatures == {q.name: signature(conn, q.sql, q.params) for q in queries}
                result['drop_probes'][name] = {'indexes': indexes, 'no_cascade_needed': True,
                    'queries_identical': True, 'bytes_saved': sum(i['bytes'] for i in before_indexes if i['name'] in indexes)}
            finally:
                conn.execute('ROLLBACK')
        assert counts(conn) == before_counts
        after_indexes = inventory(conn)
        assert [(i['name'],i['definition']) for i in before_indexes] == [(i['name'],i['definition']) for i in after_indexes]
        result['final_checks'] = {'counts_unchanged': True, 'index_definitions_unchanged': True,
                                  'original_index_count': len(after_indexes), 'experiment_indexes_remaining': 0}
        save(base / 'indexanalyse_warm_2026-12-05.json', result)
        print('INDEXANALYSE ERFOLGREICH:', args.profile, flush=True)


if __name__ == '__main__':
    main()
