SELECT 'certifications' AS tabelle, 4 AS erwartet, count(*) AS vorhanden FROM certifications
UNION ALL
SELECT 'customers' AS tabelle, 5000 AS erwartet, count(*) AS vorhanden FROM customers
UNION ALL
SELECT 'instructors' AS tabelle, 80 AS erwartet, count(*) AS vorhanden FROM instructors
UNION ALL
SELECT 'customer_certifications' AS tabelle, 5500 AS erwartet, count(*) AS vorhanden FROM customer_certifications
UNION ALL
SELECT 'instructor_certifications' AS tabelle, 80 AS erwartet, count(*) AS vorhanden FROM instructor_certifications
UNION ALL
SELECT 'courses' AS tabelle, 6 AS erwartet, count(*) AS vorhanden FROM courses
UNION ALL
SELECT 'dive_sites' AS tabelle, 5 AS erwartet, count(*) AS vorhanden FROM dive_sites
UNION ALL
SELECT 'course_sessions' AS tabelle, 300 AS erwartet, count(*) AS vorhanden FROM course_sessions
UNION ALL
SELECT 'dive_trips' AS tabelle, 100 AS erwartet, count(*) AS vorhanden FROM dive_trips
UNION ALL
SELECT 'bookings' AS tabelle, 4401 AS erwartet, count(*) AS vorhanden FROM bookings
UNION ALL
SELECT 'equipment' AS tabelle, 1000 AS erwartet, count(*) AS vorhanden FROM equipment
UNION ALL
SELECT 'equipment_allocations' AS tabelle, 3818 AS erwartet, count(*) AS vorhanden FROM equipment_allocations
UNION ALL
SELECT 'equipment_rentals' AS tabelle, 2429 AS erwartet, count(*) AS vorhanden FROM equipment_rentals
UNION ALL
SELECT 'equipment_assignments' AS tabelle, 389 AS erwartet, count(*) AS vorhanden FROM equipment_assignments
UNION ALL
SELECT 'equipment_maintenance' AS tabelle, 1000 AS erwartet, count(*) AS vorhanden FROM equipment_maintenance
UNION ALL
SELECT 'invoices' AS tabelle, 5350 AS erwartet, count(*) AS vorhanden FROM invoices;
