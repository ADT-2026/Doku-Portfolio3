# TauchDB: Reproduzierbarer Testlauf

**Testzeit (UTC):** 2026-12-05T11:08:40.233435+00:00
**Profilzeilen:** 156,778
**Wiederholungen:** 3 Reihen × (5 Warmups + 30 Messungen)
**Messung:** Standardbenchmark = Clientzeit inkl. Fetch; EXPLAIN = serverseitige Enginezeit, getrennt.

| Test | Median (ms) | p95 (ms) | Anmerkung |
|---|---:|---:|---|
| BASE customer_history | 0.6199 | 0.6436 | engine+driver |
| BASE upcoming_sessions_capacity | 0.6853 | 1.4467 | engine+driver |
| BASE available_equipment | 1.5900 | 1.6340 | engine+driver |
| BASE unpaid_overdue_invoices | 0.5282 | 0.5666 | engine+driver |
| BASE monthly_revenue | 4.5876 | 4.6343 | engine+driver |
| BASE instructor_schedule | 0.1273 | 0.1590 | engine+driver |
| BASE equipment_allocation_overlap | 0.0369 | 0.0518 | engine+driver |
| INDEX customer_history | 0.0426 | 0.0557 | experiment only: rolled back |
| INDEX upcoming_sessions_capacity | 0.6056 | 1.3783 | experiment only: rolled back |
| INDEX unpaid_overdue_invoices | 0.0850 | 0.1070 | experiment only: rolled back |
| REWRITE course_first_limit/original | 0.3190 |  | identisch |
| REWRITE course_first_limit/optimiert | 0.1830 |  | identisch |
| REWRITE equipment_range_vs_scalar/range | 1.0880 |  | identisch |
| REWRITE equipment_range_vs_scalar/scalar | 0.0350 |  | identisch |
| REWRITE history_index_aba/before | 0.5375 |  | identisch |
| REWRITE history_index_aba/index | 0.0070 |  | identisch |
| REWRITE history_index_aba/after_rollback | 0.5380 |  | identisch |

## Testintegritaet
- Alle 16 Tabellenzaehlungen nach jeder Messreihe gleich geblieben.
- Experimente mit Index DDL per ROLLBACK entfernt.
- Schreibproben per SAVEPOINT/ROLLBACK rueckgaengig gemacht.
- Die neuen Query-Rewrites wurden vor Zeitvergleich auf Ergebnisgleichheit geprueft.
- Keine Messungen von Remote-/Produktiv-Supabase vorgenommen.

## Einordnung
Dies sind lokale, warme Microbenchmarks: Zahlen sind keine Produktions-SLAs; Datenverteilung und Hardware dokumentieren.
