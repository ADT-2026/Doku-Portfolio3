SELECT id,instructor_id,start_at,end_at,status FROM course_sessions
             WHERE instructor_id=%s AND start_at>=%s ORDER BY start_at,id LIMIT 100;
