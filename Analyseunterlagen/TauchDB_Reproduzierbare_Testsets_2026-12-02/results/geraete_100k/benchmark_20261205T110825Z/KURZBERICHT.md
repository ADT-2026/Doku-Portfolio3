# TauchDB: Reproduzierbarer Testlauf

**Testzeit (UTC):** 2026-12-05T11:08:26.938096+00:00
**Profilzeilen:** 100,001
**Wiederholungen:** 3 Reihen × (5 Warmups + 30 Messungen)
**Messung:** Standardbenchmark = Clientzeit inkl. Fetch; EXPLAIN = serverseitige Enginezeit, getrennt.

| Test | Median (ms) | p95 (ms) | Anmerkung |
|---|---:|---:|---|
| BASE customer_history | 0.1308 | 0.1598 | engine+driver |
| BASE upcoming_sessions_capacity | 0.1766 | 0.3317 | engine+driver |
| BASE available_equipment | 1.2533 | 1.2859 | engine+driver |
| BASE unpaid_overdue_invoices | 0.4805 | 0.5436 | engine+driver |
| BASE monthly_revenue | 3.0023 | 3.0349 | engine+driver |
| BASE instructor_schedule | 0.1294 | 0.1650 | engine+driver |
| BASE equipment_allocation_overlap | 0.0362 | 0.0521 | engine+driver |
| INDEX customer_history | 0.0391 | 0.0424 | experiment only: rolled back |
| INDEX upcoming_sessions_capacity | 0.1673 | 0.3278 | experiment only: rolled back |
| INDEX unpaid_overdue_invoices | 0.0858 | 0.0974 | experiment only: rolled back |
| REWRITE course_first_limit/original | 0.0555 |  | identisch |
| REWRITE course_first_limit/optimiert | 0.0620 |  | identisch |
| REWRITE equipment_range_vs_scalar/range | 0.4525 |  | identisch |
| REWRITE equipment_range_vs_scalar/scalar | 0.0360 |  | identisch |
| REWRITE history_index_aba/before | 0.0880 |  | identisch |
| REWRITE history_index_aba/index | 0.0050 |  | identisch |
| REWRITE history_index_aba/after_rollback | 0.0915 |  | identisch |

## Testintegritaet
- Alle 16 Tabellenzaehlungen nach jeder Messreihe gleich geblieben.
- Experimente mit Index DDL per ROLLBACK entfernt.
- Schreibproben per SAVEPOINT/ROLLBACK rueckgaengig gemacht.
- Die neuen Query-Rewrites wurden vor Zeitvergleich auf Ergebnisgleichheit geprueft.
- Keine Messungen von Remote-/Produktiv-Supabase vorgenommen.

## Einordnung
Dies sind lokale, warme Microbenchmarks: Zahlen sind keine Produktions-SLAs; Datenverteilung und Hardware dokumentieren.
