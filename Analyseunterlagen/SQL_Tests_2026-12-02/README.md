# TauchDB: ausgeführte SQL-Tests am 02.12.2026

Die Datenbanktests aus dem Analysepaket wurden mit Supabase Local aus dem vorhandenen Repository ausgeführt. Alle vier Lastprofile sind abgeschlossen. Die Tests sind normale SQL-Anweisungen ohne eigene Testfunktionen oder PL/pgSQL-Hilfsprozeduren.

| Ordner | Inhalt |
|---|---|
| `rahmenbedingungen/` | Umgebung, Datenherkunft, Messverfahren, Versionen und Ausführungshilfen |
| `tests/` | SQL-Abfragen, Integritätsprüfungen, EXPLAIN, Indexvergleiche und zurückgerollte Schreibtests |
| `ergebnisse/` | Ergebnisbericht, Messwerte, Ergebniszeilen als CSV und Ausführungspläne |

Direkt einsteigen: [sieben SQL-Abfragen](tests/05_workload.sql), [alle Lesetests in einer SQL-Datei](tests/ALLE_LESETESTS.sql), [Ergebnisse](ergebnisse/ERGEBNISSE.md), [Rahmenbedingungen](rahmenbedingungen/RAHMENBEDINGUNGEN.md).

## SQL lokal erneut ausführen

Vom Ordner `adt/` aus, bei laufender Supabase-Instanz:

```bash
docker exec -i supabase_db_db psql -X -U postgres \
  -d tauchdb_portfolio3_standard_29k_20261202 -v ON_ERROR_STOP=1 \
  < SQL_Tests_2026-12-02/tests/05_workload.sql
```

Für andere Profile den Datenbanknamen aus `ergebnisse/<profil>/umgebung.json` und die dortigen `Q01.sql` bis `Q07.sql` verwenden. Die SQL-Dateien sind auch in einem mit der richtigen lokalen Testdatenbank verbundenen SQL-Editor ausführbar. Studio und die API-Dienste wurden für diesen SQL-Lauf nicht gestartet.

| Datei | Zweck und Erwartung |
|---|---|
| `00_schema.sql` | Beide Originalmigrationen, ausschließlich für eine neue leere Datenbank |
| `01_tabellenzahlen.sql` | Standardprofil: `erwartet = vorhanden` |
| `02_integritaet.sql` | Zwölf Prüfungen: jede Spalte `fehler` ist 0 |
| `03_datenprofil.sql` | Diagnostische Kennzahlen, keine pauschale Null-Erwartung |
| `04_indexinventar.sql` | 60 Originalindizes, aktive Trigger und RLS |
| `05_workload.sql` | Sieben Geschäftsabfragen Q1–Q7 |
| `06_ausfuehrungsplaene.sql` | EXPLAIN ANALYZE mit Buffers |
| `07_indexvergleich.sql` | Drei Kandidaten einzeln mit BEGIN/ROLLBACK |
| `08_schreibtest.sql` | Gültige Buchung, anschließend ROLLBACK |
| `09_geraetekonflikt_mit_treffer.sql` | Q7 zusätzlich mit bekannter Belegung und mindestens einem Treffer |
| `negativ/N01_*.sql` bis `N09_*.sql` | Absichtlich ungültige Änderungen; SQLSTATE steht im Kommentar |

Negativtests einzeln ausführen. Für psql `-v ON_ERROR_STOP=0 -v VERBOSITY=verbose` setzen, damit nach dem erwarteten Fehler das ROLLBACK ausgeführt wird. Nach einem sofortigen Constraintfehler kann `SET CONSTRAINTS` zusätzlich `25P02` melden; maßgeblich ist der erste fachliche Fehler. Beim Test ohne Allokationsdetail entsteht der erwartete Fehler erst bei `SET CONSTRAINTS ALL IMMEDIATE`.

Die großen `ergebnisse/<profil>/01_import.sql` enthalten vollständige CSV-Daten als `COPY FROM STDIN`; sie sind Importartefakte für eine leere Testdatenbank. Zum Wiederholen der Tests werden sie nicht benötigt.

Die vier Testdatenbanken und die lokale Supabase-Instanz bleiben zur Nachprüfung bestehen. Es wurde kein Datenbank-Reset ausgeführt und kein Index dauerhaft ergänzt. Die Python-Dateien unter `rahmenbedingungen/` dokumentieren die automatisierte Ausführung der SQL-Dateien; die einzelnen Tests sind direkt als SQL verwendbar.
