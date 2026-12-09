SELECT id,customer_id,booked_at,booking_status FROM bookings
             WHERE customer_id=11558 ORDER BY booked_at DESC,id DESC LIMIT 50;
