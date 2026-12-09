SELECT s.id,s.start_at,s.max_participants,count(b.id) AS occupancy
             FROM course_sessions s LEFT JOIN bookings b ON b.session_id=s.id AND b.booking_status='confirmed'
             WHERE s.status='planned' AND s.start_at>=%s AND s.start_at<%s
             GROUP BY s.id ORDER BY s.start_at,s.id LIMIT 50;
