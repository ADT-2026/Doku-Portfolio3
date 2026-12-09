# Testmatrix / Abgabestruktur

Alle Testsets laufen im **lokalen Docker-PostgreSQL**, immer gegen die zwei Originalmigrationen. `all` führt sämtliche automatisierbaren Testsets aus. Bei abweichenden Daten entscheidet der Test anhand des lokalen `manifest.json` bzw. realer Daten, nicht anhand blind kopierter IDs.

| Testset | Ziel | Konkrete Prüfmethode | Erwartetes Ergebnis | Ausgabe |
|---|---|---|---|---|
| **T00 Schema** | 16 Tabellen, Index-/Constraint-/Trigger-Struktur | `00_schema_original.sql` installiert; Inventar auslesen | keine SQL-Fehler, 16 Tabellen | `prepare.json`, `sql/04_*` |
| **T01 Generator & Wiederholbarkeit** | 4 historische Datenprofile + optionaler Buchungsstresstest | Generator v3, Seed 42, `inspect_dataset.py`, optional zweite Generierung/Hashvergleich | gleiche 16 CSV-SHA-256 bei gleichen Parametern/Versionen | `data/manifest.json`, `determinism.json` |
| **T02 PostgreSQL Import** | Echter COPY-Import mit Constraint-/Triggerkosten | `COPY FROM STDIN`, Commit, `ANALYZE` | jede Tabellenzählung exakt Manifest | `postgres_copy_import.log`, `prepare.json` |
| **T03 Integrität** | 12 Geschäftsregeln | `02_integritaet_original.sql` + Generatorverify | alle 12 Fehlerzähler = 0 | `integrity_12.json` |
| **T04 Negativtests** | 9 erwartete Datenbankfehler | `negativ/N01..N09`, jeweils eigene Transaktion/Rollback | neun passende SQLSTATE-Codes | `negative_9.json` |
| **T05 Datenprofil** | Repräsentativität/Verteilung | Lehrerbelegung, Buchungen vor Kundenanlage, Gerätetypen | diagnostische Werte, keine falsche Nullforderung | `data_profile.json` |
| **T06 SELECT Q01–Q07** | Standardgeschäftsprozesse | 3 Reihen × 5 Warmups + 30 Wiederholungen, Query-Ergebnishash | fehlerfreie SELECTs, Ergebnis stabil | `pg_benchmark_round_*.json` |
| **T07 Ausführungspläne** | Engpässe identifizieren | `EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)` | Pläne, Planning-/Execution-Time, Buffers protokolliert | `pg_benchmark_round_*.json` |
| **T08 Drei Indexkandidaten** | Kundenhistorie, geplante Termine, offene Rechnungen | Transaktion: `CREATE INDEX`, messen, `ROLLBACK` | Ergebnisse vor/nach gleich, kein Index verbleibt | `index_experiments` |
| **T09 Schreibperformance** | gültiges INSERT; Kosten durch Index | negativer PK-Wert, `SAVEPOINT` + `ROLLBACK` | keine Zeilen/Sequenzen dauerhaft verändert | `write_baseline`, `write_after` |
| **T10 Query-Rewrites** | Kurs-LIMIT vor JOIN; Intervalle GiST vs B-Tree | Ergebnisgleichheit und alternierende EXPLAIN-Messungen | gleiche Ergebnismengen, dokumentierte Zeiten | `extra_query_rewrites_and_aba.json` |
| **T11 A/B/A & Parallelität** | Rücktest nach Index-Rollback; 1/4/16 Clients | A/B/A, Python-Concurrency, optional pgbench-CLI | messbarer Vergleich, keine langlebige Änderung | `extra_...json`, `pgbench_concurrency.csv` |
| **T12 Indexkosten & Abschluss** | Speicher, redundante Indizes, Datenunveränderlichkeit | Größen, `pg_stat_...`, Counts und Experimentindex-Abwesenheit | Zählwerte erhalten, keine Testindizes | `sql/12_*`, `sql/13_*`, Nachkontrollen |

## SQL-Dateien, die ihr manuell öffnen könnt

`sql/00_schema_original.sql`: die zwei unveränderten Migrationsskripte, **ausschließlich auf LEERER lokaler Testdatenbank**.

`sql/02_integritaet_original.sql` und `sql/negativ/`: durch den lokalen Messlauf mehrfach geprüfte Regeln, auch einzeln im SQL-Editor lesbar. Negativtests **sollen fehlschlagen** (SQLSTATE dokumentiert); nicht gegen andere Datenbanken ausführen.

`sql/05_workload_beispiel_standard.sql` und `sql/06_ausfuehrungsplaene_beispiel_standard.sql`: die **konkreten Beispielparameter des ursprünglichen Standardprofils**. Für ein anderes Profil die automatisch erzeugten `results/<profil>/benchmark_*/Q01...Q07.sql` benutzen.

`sql/10_kurs_rewrite_vergleich_psql.sql`: dynamischer Kursterminvergleich, **psql** (enthält psql-Metabefehle).

`sql/11_ausruestung_intervalle_vergleich.sql`: resultatsbezogene Prüfung der Intervall-Äquivalenz.

`sql/12_redundante_indexanalyse.sql`, `sql/13_db_groessen_und_indexnutzung.sql`, `sql/14_weitere_konsistenzpruefungen.sql`: lesende Analysen.

## Erlaubte Interpretationen

- **Execution Time** im JSON-EXPLAIN ist eine serverseitige Messung, nicht API-/HTTP-Latenz.
- `benchmark_round_*.json` misst Client-Laufzeiten inkl. Treiber/Fetch und enthält zusätzlich EXPLAIN-Pläne: **nicht ohne Kennzeichnung mischen**.
- Die Profile `geraete_100k` und `geraete_1m` skalieren vor allem **Ausrüstung**, nicht Buchungen.
- `betrieb_100k_buchungen` ist ein **neuer** zusätzlicher Lastprofil-Versuch, kein behaupteter Nachlauf der alten 263.778-Zeilen-Cloud-Datenbank. Tatsächliche Zeilenanzahl erst nach Generierung aus `manifest.json` zitieren.
- Die Testprofile haben teils Datenqualitätsartefakte (z. B. Instructor-Verteilung, angelegte Kundenzeitpunkte). Deshalb ist dies ein synthetischer Microbenchmark.
- Experimentelle Indizes **nicht** permanent zu Produktionsindizes machen, ohne Nutzungsprofil, UPDATE/INSERT-Kosten und RLS zu prüfen.
- Statistische Lasttests unter **pgbench** sind kurze Hotspot-Tests; hier nicht als SLA-/Dauerlast-Tests bezeichnen.
