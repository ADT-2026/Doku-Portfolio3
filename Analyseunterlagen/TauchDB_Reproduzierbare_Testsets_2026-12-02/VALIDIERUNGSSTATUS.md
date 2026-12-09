# Nachweis der Paketpruefung

## Lokale Nachpruefung am 05.12.2026

Docker Desktop, PostgreSQL 17.11/ARM64, eigenes Projekt und Volume pro Profil. Alle fuenf Profile wurden nacheinander mit `all --rounds 3 --reps 30 --warmup 5` ausgefuehrt. Danach lief `scripts/indexanalyse.py` fuer alle drei Kandidaten je Profil mit denselben Wiederholungszahlen.

| Profil | Gesamtzeilen | Buchungen | Integritaet | Negativtests | Index-A/B/A |
|---|---:|---:|---|---|---|
| standard_29k | 29.462 | 4.401 | 12/12 | 9/9 | 3/3 Kandidaten |
| geraete_100k | 100.001 | 4.401 | 12/12 | 9/9 | 3/3 Kandidaten |
| betrieb_157k | 156.778 | 27.671 | 12/12 | 9/9 | 3/3 Kandidaten |
| geraete_1m | 1.000.004 | 4.401 | 12/12 | 9/9 | 3/3 Kandidaten |
| betrieb_100k_buchungen | 302.698 | 111.197 | 12/12 | 9/9 | 3/3 Kandidaten |

Alle 4.050 gewerteten A/B/A-Ausfuehrungen: `Shared Read Blocks = 0`; jede Variante nach fuenf verworfenen Warmups. Alle 45 A/B/A-Reihen liefern identische Ergebnis-Hashes vor Indexanlage, mit Index und nach Rollback. Tabellenzahlen und die 60 Originalindexdefinitionen sind pro Profil unveraendert. Keine Experimentindizes verblieben. Python- und pgbench-Paralleltests mit 1/4/16 Clients ebenfalls ausgefuehrt; diese verwenden den urspruenglichen Indexbestand.

**Runnerkorrektur:** Vorher wurden SQL-Kommentare erst nach dem Aufteilen an Semikolons entfernt. Semikolons in Kommentaren erzeugten dadurch ungueltige Anweisungen. `simple_sql_statements()` entfernt Ganzzeilenkommentare jetzt zuerst. Die neun echten Negativtests und `python3 scripts/test_suite_sql.py` (zwei Regressionstests) bestehen. Keine Aenderung an den Schema- oder Negativtest-SQL-Dateien. Der erste fehlerhafte Negativtestnachweis liegt unter `results/standard_29k/negative_9_vor_runnerkorrektur_2026-12-05.json`.

**Nachweise pro Profil:** `lauf_2026-12-05.log`, `integrity_12.json`, `negative_9.json`, `benchmark_20261205*/`, `pgbench_concurrency.csv`, `indexanalyse_warm_2026-12-05.json` und zugehoeriges Log unter `results/<profil>/`. Der [Bericht im Repo](../TauchDB/analysen/indexanalyse_2026-12-05/INDEXANALYSE.md) enthaelt Messwerttabellen, Indexkosten und Dateihashes. Testserver nach Abschluss gestoppt, Volumes erhalten.

## Historischer Pruefstand bei Paketerstellung am 02.12.2026

Die folgenden Angaben dokumentieren die damalige Erstellungsumgebung. Die dort offenen serverseitigen Schritte wurden durch die oben belegte Nachpruefung abgeschlossen.

## Lokal in dieser Erstellungsumgebung tatsaechlich gelaufen

- **Originalgenerator v3:** Standardprofil, Seed 42, as_of_date 2026-11-22, 16 Tabellen, **29.462 Zeilen**.
- **Unabhaengiger CSV-Validator:** `passed=true`, **67.553 Checks**, **0 Fehler**.
- **Quelldateien:** `source/generator/tauchdb_generator_v3.py` bit-identisch zur ursprünglichen Nutzer-ZIP; `sql/00_schema_original.sql` bit-identisch zu `SQL_Tests_2026-12-02.zip`.
- **Strukturcheck:** 16 `CREATE TABLE`, 12 Integritätsabfragen, 9 SQLSTATE-Negativtestdateien, 7 Workload-Queries.
- **Python/Bash:** Python-Syntax/Bytecode-Compile für sämtliche Runner/Generator-Module und `bash -n` für Startskripte bestanden.

## Hier nicht ausführbar und daher noch offen

- Docker-/PostgreSQL-17.11-Migration und realer SQL-`COPY FROM STDIN`-Import.
- Alle 12 serverseitigen Integritätsabfragen und neun SQL-Negativtests im neuen Container.
- Drei Indexkandidaten (Transaktions-Rollback), sieben Q01–Q07-Messungen, A/B/A, Query-Rewrites, INSERT-Performance sowie 1/4/16-Paralleltests auf dem **neuen Paket**.

**Grund:** In der Erstellungsumgebung sind weder Docker noch PostgreSQL verfügbar. Die bereits am 02.12.2026 früher gelaufenen lokalen Messergebnisse stehen zum Vergleich unter `reference/`. Diese gelten **nicht** als Durchführung des neuen Testpakets.

## Abnahmekriterium auf eurem Rechner

1. `./run.sh standard_29k all --rounds 1 --reps 5 --warmup 1`
2. Testende muss `TESTLAUF ERFOLGREICH: standard_29k` ausgeben.
3. `results/standard_29k/integrity_12.json`: 12 Einträge mit `passed=true`.
4. `results/standard_29k/negative_9.json`: 9 Einträge mit `passed=true` und erwarteten SQLSTATE-Codes.
5. Unter `results/standard_29k/benchmark_*/`: sieben Basisabfragen, drei Indexkandidaten mit `results_identical=true`, keine verbliebenen Testindizes.
6. Nach dem Smoke-Test die vollständigen Wiederholungszahlen `--rounds 3 --reps 30 --warmup 5` durchführen.
