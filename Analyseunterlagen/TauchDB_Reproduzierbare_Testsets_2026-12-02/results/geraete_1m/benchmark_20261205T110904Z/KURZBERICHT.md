# TauchDB: Reproduzierbarer Testlauf

**Testzeit (UTC):** 2026-12-05T11:09:08.576013+00:00
**Profilzeilen:** 1,000,004
**Wiederholungen:** 3 Reihen × (5 Warmups + 30 Messungen)
**Messung:** Standardbenchmark = Clientzeit inkl. Fetch; EXPLAIN = serverseitige Enginezeit, getrennt.

| Test | Median (ms) | p95 (ms) | Anmerkung |
|---|---:|---:|---|
| BASE customer_history | 0.1376 | 0.1762 | engine+driver |
| BASE upcoming_sessions_capacity | 0.1836 | 0.3454 | engine+driver |
| BASE available_equipment | 1.2537 | 1.2825 | engine+driver |
| BASE unpaid_overdue_invoices | 4.8762 | 5.1541 | engine+driver |
| BASE monthly_revenue | 21.4184 | 22.3423 | engine+driver |
| BASE instructor_schedule | 0.1419 | 0.1841 | engine+driver |
| BASE equipment_allocation_overlap | 0.0395 | 0.0587 | engine+driver |
| INDEX customer_history | 0.0399 | 0.0473 | experiment only: rolled back |
| INDEX upcoming_sessions_capacity | 0.1760 | 0.3435 | experiment only: rolled back |
| INDEX unpaid_overdue_invoices | 0.0935 | 0.1074 | experiment only: rolled back |
| REWRITE course_first_limit/original | 0.0560 |  | identisch |
| REWRITE course_first_limit/optimiert | 0.0650 |  | identisch |
| REWRITE equipment_range_vs_scalar/range | 0.4455 |  | identisch |
| REWRITE equipment_range_vs_scalar/scalar | 0.0710 |  | identisch |
| REWRITE history_index_aba/before | 0.0890 |  | identisch |
| REWRITE history_index_aba/index | 0.0050 |  | identisch |
| REWRITE history_index_aba/after_rollback | 0.0900 |  | identisch |

## Testintegritaet
- Alle 16 Tabellenzaehlungen nach jeder Messreihe gleich geblieben.
- Experimente mit Index DDL per ROLLBACK entfernt.
- Schreibproben per SAVEPOINT/ROLLBACK rueckgaengig gemacht.
- Die neuen Query-Rewrites wurden vor Zeitvergleich auf Ergebnisgleichheit geprueft.
- Keine Messungen von Remote-/Produktiv-Supabase vorgenommen.

## Einordnung
Dies sind lokale, warme Microbenchmarks: Zahlen sind keine Produktions-SLAs; Datenverteilung und Hardware dokumentieren.
