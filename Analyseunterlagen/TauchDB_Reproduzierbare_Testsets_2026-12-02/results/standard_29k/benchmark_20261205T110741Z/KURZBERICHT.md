# TauchDB: Reproduzierbarer Testlauf

**Testzeit (UTC):** 2026-12-05T11:07:43.337266+00:00
**Profilzeilen:** 29,462
**Wiederholungen:** 3 Reihen × (5 Warmups + 30 Messungen)
**Messung:** Standardbenchmark = Clientzeit inkl. Fetch; EXPLAIN = serverseitige Enginezeit, getrennt.

| Test | Median (ms) | p95 (ms) | Anmerkung |
|---|---:|---:|---|
| BASE customer_history | 0.1172 | 0.1414 | engine+driver |
| BASE upcoming_sessions_capacity | 0.1731 | 0.3112 | engine+driver |
| BASE available_equipment | 0.1761 | 0.2145 | engine+driver |
| BASE unpaid_overdue_invoices | 0.1546 | 0.2665 | engine+driver |
| BASE monthly_revenue | 0.7680 | 0.7984 | engine+driver |
| BASE instructor_schedule | 0.1295 | 0.1684 | engine+driver |
| BASE equipment_allocation_overlap | 0.0365 | 0.0541 | engine+driver |
| INDEX customer_history | 0.0391 | 0.0442 | experiment only: rolled back |
| INDEX upcoming_sessions_capacity | 0.1655 | 0.3217 | experiment only: rolled back |
| INDEX unpaid_overdue_invoices | 0.0852 | 0.1165 | experiment only: rolled back |
| REWRITE course_first_limit/original | 0.0550 |  | identisch |
| REWRITE course_first_limit/optimiert | 0.0640 |  | identisch |
| REWRITE equipment_range_vs_scalar/range | 0.0380 |  | identisch |
| REWRITE equipment_range_vs_scalar/scalar | 0.0370 |  | identisch |
| REWRITE history_index_aba/before | 0.0740 |  | identisch |
| REWRITE history_index_aba/index | 0.0050 |  | identisch |
| REWRITE history_index_aba/after_rollback | 0.0730 |  | identisch |

## Testintegritaet
- Alle 16 Tabellenzaehlungen nach jeder Messreihe gleich geblieben.
- Experimente mit Index DDL per ROLLBACK entfernt.
- Schreibproben per SAVEPOINT/ROLLBACK rueckgaengig gemacht.
- Die neuen Query-Rewrites wurden vor Zeitvergleich auf Ergebnisgleichheit geprueft.
- Keine Messungen von Remote-/Produktiv-Supabase vorgenommen.

## Einordnung
Dies sind lokale, warme Microbenchmarks: Zahlen sind keine Produktions-SLAs; Datenverteilung und Hardware dokumentieren.
