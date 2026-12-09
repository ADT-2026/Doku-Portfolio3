BEGIN;
INSERT INTO bookings(id,customer_id,session_id,booked_at,booking_status) VALUES (-1000000000,1,4,'2026-11-22 12:00+01','confirmed');
ROLLBACK;
