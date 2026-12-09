-- Q1: Baseline, Index, Vergleich; identische Parameter
EXPLAIN (ANALYZE, BUFFERS) SELECT id,customer_id,booked_at,booking_status FROM bookings
             WHERE customer_id=1058 ORDER BY booked_at DESC,id DESC LIMIT 50;
BEGIN;
CREATE INDEX ix_test_bookings_customer_booked ON bookings (customer_id, booked_at DESC, id DESC);
EXPLAIN (ANALYZE, BUFFERS) SELECT id,customer_id,booked_at,booking_status FROM bookings
             WHERE customer_id=1058 ORDER BY booked_at DESC,id DESC LIMIT 50;
SELECT pg_relation_size('ix_test_bookings_customer_booked') AS index_bytes;
ROLLBACK;
-- Q2: Baseline, Index, Vergleich; identische Parameter
EXPLAIN (ANALYZE, BUFFERS) SELECT s.id,s.start_at,s.max_participants,count(b.id) AS occupancy
             FROM course_sessions s LEFT JOIN bookings b ON b.session_id=s.id AND b.booking_status='confirmed'
             WHERE s.status='planned' AND s.start_at>='2026-11-22' AND s.start_at<'2027-11-22'
             GROUP BY s.id ORDER BY s.start_at,s.id LIMIT 50;
BEGIN;
CREATE INDEX ix_test_sessions_planned_start ON course_sessions (start_at, id) WHERE status = 'planned';
EXPLAIN (ANALYZE, BUFFERS) SELECT s.id,s.start_at,s.max_participants,count(b.id) AS occupancy
             FROM course_sessions s LEFT JOIN bookings b ON b.session_id=s.id AND b.booking_status='confirmed'
             WHERE s.status='planned' AND s.start_at>='2026-11-22' AND s.start_at<'2027-11-22'
             GROUP BY s.id ORDER BY s.start_at,s.id LIMIT 50;
SELECT pg_relation_size('ix_test_sessions_planned_start') AS index_bytes;
ROLLBACK;
-- Q4: Baseline, Index, Vergleich; identische Parameter
EXPLAIN (ANALYZE, BUFFERS) SELECT id,customer_id,due_at,total_amount FROM invoices
             WHERE paid_at IS NULL AND due_at < '2026-11-22' ORDER BY due_at,id LIMIT 100;
BEGIN;
CREATE INDEX ix_test_invoices_due_unpaid ON invoices (due_at, id) WHERE paid_at IS NULL;
EXPLAIN (ANALYZE, BUFFERS) SELECT id,customer_id,due_at,total_amount FROM invoices
             WHERE paid_at IS NULL AND due_at < '2026-11-22' ORDER BY due_at,id LIMIT 100;
SELECT pg_relation_size('ix_test_invoices_due_unpaid') AS index_bytes;
ROLLBACK;
