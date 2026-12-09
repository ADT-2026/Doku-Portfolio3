# TauchDB — 13 reproduzierbare PostgreSQL-Testsets

Stand 02.12.2026 · Für Advanced Databases / Portfolio 3.

**Nachprüfung 05.12.2026:** Alle fünf Profile wurden jetzt lokal mit PostgreSQL 17.11 ausgeführt: je drei Reihen, fünf Warmups und 30 Messungen. Je Profil bestanden 12 Integritäts- und neun Negativtests. Die ergänzende A/B/A-Messung aller drei Indexkandidaten enthält 4.050 gewertete Ausführungen mit `Shared Read Blocks = 0`. Auswertung: [Indexanalyse im TauchDB-Repo](../TauchDB/analysen/indexanalyse_2026-12-05/INDEXANALYSE.md). Der Runner wurde für Semikolons in Ganzzeilenkommentaren korrigiert; Schema und fachliche SQL-Tests blieben unverändert.

Das Paket rekonstruiert die **wirklich durchgeführten** Tests aus `SQL_Tests_2026-12-02.zip`, dem Generator v3 und der nachfolgenden PostgreSQL-Analyse. Neu integriert sind die SQL-Rewrites (Kursterminabfrage, Ausrüstungsintervalle), eine strenge A/B/A-Indexmessung und ein **optionales** buchungsintensives Profil. Der eigene Server läuft lokal unter Docker und greift **nicht** auf Supabase, Produktionsdaten oder das GitHub-Repository zu.

## Voraussetzungen

- Docker Engine/Desktop mit Docker Compose V2, Bash (Linux / macOS / WSL2), Python 3 auf dem Host für die optionale `pgbench`-Auswertung.
- Internet nur zum erstmaligen Laden der beiden Docker-Images und der Python-Pakete.
- Für das Million-Datensatzprofil ausreichend Platz und idealerweise mindestens 8 GiB RAM.
- Server: `postgres:17.11`. Python-Runner: `python:3.12.8-slim`; Python-Pakete in `requirements.txt` versioniert.

## Schnellstart

```bash
unzip TauchDB_Reproduzierbare_Testsets_2026-12-02.zip
cd TauchDB_Reproduzierbare_Testsets_2026-12-02
chmod +x run.sh
./run.sh standard_29k all
```

Dies startet einen PostgreSQL-Container für das ausgewählte Profil und führt automatisch durch: Originalmigrationen → deterministischer Generator → CSV-Validator → echter `COPY FROM STDIN`-Import → `ANALYZE` → zwölf Integritätschecks → neun Negativtests → sieben SQL-Workloads → `EXPLAIN ANALYZE` → drei Indexkandidaten innerhalb Transaktionen → Schreibprobe mit `ROLLBACK` → Query-Rewrite-Vergleiche → A/B/A → 1/4/16-Client-Parallelität → Ergebnissicherung.

**Standard:** drei Messreihen mit jeweils fünf Warmups und 30 Messungen pro Abfrage. `pgbench` misst zusätzlich drei kurze Reihen mit 1, 4 und 16 Clients. Sämtliche Resultate entstehen **erst beim Ausführen**, es werden keine historischen Zahlen als aktuelle Messwerte ausgegeben.

### Profile

| Kommando | Fokus | Historische Referenz |
|---|---|---|
| `./run.sh standard_29k all` | Basismodell, alle 16 Tabellen | 29.462 Zeilen |
| `./run.sh geraete_100k all` | Inventar-Last | 100.001 Zeilen |
| `./run.sh betrieb_157k all` | Mehr operative Buchungen/Termine | 156.778 Zeilen |
| `./run.sh geraete_1m all` | Million Datensätze, überwiegend Inventar | 1.000.004 Zeilen |
| `./run.sh betrieb_100k_buchungen all` | Zusätzliches Buchungsprofil, tatsächliche Zahl aus Manifest | am 05.12. ausgeführt: 111.197 Buchungen, 302.698 Gesamtzeilen |

Diese Angaben für die ersten vier Profile sind Ergebnisse des **alten lokalen Testlaufs**; sie werden beim erneuten Test validiert, nicht als garantiert vorausgesetzt. Unterschiede in der Faker-/NumPy-Version können CSV-Hashes und einzelne Gesamtsummen beeinflussen.

### Für einen kurzen Probelauf

```bash
./run.sh standard_29k all --rounds 1 --reps 5 --warmup 1
```

### Alternativer Seed 99 (nur Offline-Generator)

```bash
./run_seed_variation.sh 99
```

Dies erstellt 16 neue CSV-Dateien plus `inspect_dataset.py`-Protokoll **ohne Zugriff auf PostgreSQL**. Bei gleicher Paketversion und gleichem Seed kann so auch ein zweiter Testdatensatz reproduziert werden.

### Nur Generieren, Importieren und Validieren

```bash
./run.sh standard_29k prepare --check-determinism
./run.sh standard_29k verify
```

### Neue Messungen auf unverändertem Testbestand

```bash
./run.sh standard_29k benchmark --rounds 3 --reps 30 --warmup 5
```

Eine zweite `all`-Ausführung erkennt bereits geladene Daten an den exakten Manifest-Tabellenzahlen und **importiert nicht noch einmal**. Jede Benchmarkserie bekommt einen neuen Unterordner.

### Andere Profile ohne Datenkonflikte

Jedes Profil erhält durch den Compose-Projektnamen ein **eigenes PostgreSQL-Volume**. Das heißt, ihr könnt Standard-, 157k- und Million-Profil getrennt ausführen, ohne das jeweils andere zurückzusetzen. Der Datenbank-Port ist aus Sicherheitsgründen nicht auf den Host veröffentlicht. `docker compose -p tauchdb_tests_standard_29k exec db psql -U postgres -d tauchdb_bench` öffnet die SQL-Shell.

### Test beenden, Daten behalten

```bash
docker compose -p tauchdb_tests_standard_29k down
```

`docker compose down -v` würde die Datenbank im Profilvolume **löschen**. Es ist bewusst **nicht** Bestandteil der Skripte. Kein automatischer `TRUNCATE`, `DROP DATABASE`, `DELETE` oder Produktionsimport.

## Ergebnisdateien

Nach dem Test erscheinen unter `results/<profil>/`:

```text
prepare.json                           # Profil, Zeilen, CSV-SHA256, Versionen, COPY-Zeit
postgres_copy_import.log              # echter COPY-Import
postgres_generator_verify.log         # Validator + 9 Fehlerfaelle
integrity_12.json / negative_9.json   # maschinenlesbare Checks
data_profile.json                     # Verteilungs-/Repräsentativitätsmerkmale
benchmark_<datum>/
  Q01_*.sql ... Q07_*.sql              # exakt getestete SQL-Abfragen
  pg_benchmark_round_1..3.json        # Rohmessungen, EXPLAIN JSON, Indizes, Writes, Clients
  extra_query_rewrites_and_aba.json   # Rewrite-/Intervall-/A/B/A-Messreihen
  summary.csv / KURZBERICHT.md        # aggregierte Kernergebnisse
pgbench_concurrency.csv               # Clientzahlen und TPS, falls pgbench verfuegbar
```

## Wissenschaftliche Abgrenzung

1. Die ursprünglichen 4 Profile und die Originalmigrationen sind die Ausgangsbasis. Das 100k-Buchungen-Profil sowie die neu automatisierten A/B/A-Testsets sind **Erweiterungen**.
2. Messwerte sind **nicht hardwareunabhängig**. Dokumentiert CPU, RAM, PostgreSQL-, Docker- und Bibliotheksversionen; verwendet pro Vergleich dieselbe Maschine.
3. Laufzeiten aus `EXPLAIN ANALYZE` sind nicht mit Client-Medianen oder Cloud-Netzwerklatenz gleichzusetzen.
4. Die Query-Umschreibung zu „Top 50 Kurstermine zuerst“ ist nur gültig, wenn `LIMIT`/`ORDER BY` **nicht** von einem Buchungsaggregat abhängt; der automatische Ergebnisvergleich schützt vor einer falschen Interpretation im ausgewählten Datensatz.
5. SQL Negativtests **müssen** mit dem erwarteten SQLSTATE scheitern, um zu bestehen. Die Ausführung wird stets zurückgerollt.
6. Die Datenprofile sind synthetisch und enthalten bekannte Repräsentativitätsprobleme; diese Ergebnisse nicht als Produktionsbenchmark verkaufen.

Alle 13 Testsets und die erwarteten Ergebnisse stehen in [TESTMATRIX.md](TESTMATRIX.md). Für die vier Kurzvorträge siehe [TEAM_AUFTEILUNG_3MIN.md](TEAM_AUFTEILUNG_3MIN.md).

## Status und Sicherheit

Die Paket-Erstellungsumgebung erlaubte am 02.12. nur statische Prüfungen. Die **lokale Nachprüfung am 05.12.2026 ist für alle fünf Profile erfolgreich abgeschlossen**. Details und Nachweisdateien stehen in [VALIDIERUNGSSTATUS.md](VALIDIERUNGSSTATUS.md). Die Hauptvergleichsmessungen verwenden warmen Cache; vor jeder Variante werden fünf Warmups verworfen. Experimentelle Indizes und Schreibproben wurden zurückgerollt, Testcontainer anschließend ohne Datenlöschung gestoppt. Bei einem neuen Lauf bleiben dessen tatsächliche Prüfresultate maßgeblich.
