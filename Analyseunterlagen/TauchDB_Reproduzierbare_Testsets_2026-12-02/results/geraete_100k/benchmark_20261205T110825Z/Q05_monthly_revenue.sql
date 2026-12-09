SELECT date_trunc('month',issued_at::timestamp)::date AS month,
             count(*) AS invoices,sum(total_amount) AS gross FROM invoices
             WHERE issued_at>=%s AND issued_at<%s
             GROUP BY 1 ORDER BY 1;
