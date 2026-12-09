# TauchDB: Reproduzierbarer Testlauf

**Testzeit (UTC):** 2026-12-05T11:09:28.385308+00:00
**Profilzeilen:** 302,698
**Wiederholungen:** 3 Reihen × (5 Warmups + 30 Messungen)
**Messung:** Standardbenchmark = Clientzeit inkl. Fetch; EXPLAIN = serverseitige Enginezeit, getrennt.

| Test | Median (ms) | p95 (ms) | Anmerkung |
|---|---:|---:|---|
| BASE customer_history | 2.3222 | 2.3525 | engine+driver |
| BASE upcoming_sessions_capacity | 2.6248 | 5.5894 | engine+driver |
| BASE available_equipment | 0.6774 | 0.7127 | engine+driver |
| BASE unpaid_overdue_invoices | 1.0209 | 1.0934 | engine+driver |
| BASE monthly_revenue | 14.6211 | 14.8268 | engine+driver |
| BASE instructor_schedule | 0.1364 | 0.1633 | engine+driver |
| BASE equipment_allocation_overlap | 0.0374 | 0.0504 | engine+driver |
| INDEX customer_history | 0.0507 | 0.0591 | experiment only: rolled back |
| INDEX upcoming_sessions_capacity | 2.2812 | 5.2595 | experiment only: rolled back |
| INDEX unpaid_overdue_invoices | 0.0920 | 0.1061 | experiment only: rolled back |
| REWRITE course_first_limit/original | 1.3515 |  | identisch |
| REWRITE course_first_limit/optimiert | 0.3840 |  | identisch |
| REWRITE equipment_range_vs_scalar/range | 1.5670 |  | identisch |
| REWRITE equipment_range_vs_scalar/scalar | 0.0340 |  | identisch |
| REWRITE history_index_aba/before | 2.1310 |  | identisch |
| REWRITE history_index_aba/index | 0.0110 |  | identisch |
| REWRITE history_index_aba/after_rollback | 2.1270 |  | identisch |

## Testintegritaet
- Alle 16 Tabellenzaehlungen nach jeder Messreihe gleich geblieben.
- Experimente mit Index DDL per ROLLBACK entfernt.
- Schreibproben per SAVEPOINT/ROLLBACK rueckgaengig gemacht.
- Die neuen Query-Rewrites wurden vor Zeitvergleich auf Ergebnisgleichheit geprueft.
- Keine Messungen von Remote-/Produktiv-Supabase vorgenommen.

## Einordnung
Dies sind lokale, warme Microbenchmarks: Zahlen sind keine Produktions-SLAs; Datenverteilung und Hardware dokumentieren.
