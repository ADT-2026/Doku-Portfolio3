SELECT id,customer_id,booked_at,booking_status FROM bookings
             WHERE customer_id=1304 ORDER BY booked_at DESC,id DESC LIMIT 50;
