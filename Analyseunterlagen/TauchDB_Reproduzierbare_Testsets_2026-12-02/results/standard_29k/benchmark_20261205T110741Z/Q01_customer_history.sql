SELECT id,customer_id,booked_at,booking_status FROM bookings
             WHERE customer_id=%s ORDER BY booked_at DESC,id DESC LIMIT 50;
