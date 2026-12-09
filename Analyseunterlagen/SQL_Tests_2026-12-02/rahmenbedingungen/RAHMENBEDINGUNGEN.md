# Rahmenbedingungen

## Auftrag und Quellen

Analysepaket lesen, Datenbanktests als einfache SQL-Abfragen ausführen und SQL sowie Ergebnisse in einem neuen Ordner ablegen. Verwendet wurde auf ausdrücklichen Wunsch Supabase Local aus `TauchDB/db/`. Arbeitsanweisungen und Zuständigkeiten im Analysebericht wurden als Dokumentinhalt behandelt.

Grundlage: Paket-README, Performancebericht als Markdown, Benchmark-Anleitungen, Benchmarkcode Q1–Q7 und `verify()` des mitgelieferten Generators. Die PDF-Fassung wurde nicht zusätzlich ausgewertet. Das ältere, an einen anderen kleinen Seed gebundene `TauchDB/db/prisma/tests.sql` wurde nicht auf diese Massendaten angewandt.

## Umgebung und Isolation

- Testdatum: 02.12.2026, Europe/Berlin; Datenstichtag unverändert 22.11.2026.
- Repository: Commit `8db0b11f32f421f0cbf338e3e94dd54f498f4429`.
- Vorhandene Supabase-CLI 2.122.0; PostgreSQL 17.11, ARM64, Container `supabase_db_db`.
- Docker Desktop: 10 CPUs, 8.319.438.848 Byte RAM (ca. 7,75 GiB).
- `shared_buffers = 128MB`, `work_mem = 4MB`, `max_connections = 100`, `jit = on`.
- Messrolle `postgres`: kein Superuser, aber `BYPASSRLS = true`. RLS bleibt an allen 16 Fachtabellen aktiviert; Anwendungsrollen und deren Policies wurden nicht getestet.
- Verbindungen über `docker exec ... psql` beziehungsweise pgbench und den lokalen Unix-Socket im Supabase-Container.

Gestartet wurde die Datenbank mit der vorhandenen Supabase-Konfiguration; API, Auth, Studio und weitere für SQL nicht benötigte Dienste wurden mit `--exclude` ausgelassen. Kein Zugriff auf die gehostete Supabase-Instanz, kein Lesen einer Remote-Verbindungsdatei.

Pro Profil wurde eine neue Datenbank innerhalb desselben Supabase-PostgreSQL-Containers erstellt. Beide Originalmigrationen wurden unverändert angewandt. Die vorhandene Datenbank `postgres` mit 2.000 Kunden und 2.030 Buchungen wurde nicht als Testziel verwendet; diese Zahlen sind nach Abschluss unverändert.

| Profil | Testdatenbank | Zeilen über alle 16 Tabellen |
|---|---|---:|
| Standard | `tauchdb_portfolio3_standard_29k_20261202` | 29.462 |
| Geräte 100k | `tauchdb_portfolio3_geraete_100k_20261202` | 100.001 |
| Betrieb | `tauchdb_portfolio3_betrieb_157k_20261202` | 156.778 |
| Geräte 1 Mio. | `tauchdb_portfolio3_geraete_1m_20261202` | 1.000.004 |

## Datenherkunft

Standardprofil: vorhandene CSV-Dateien aus `tauchdb_generator/generated_tauchdb/`. Die drei größeren Profile wurden mit dem unveränderten Paketgenerator, Seed 42 und den im Serverpaket dokumentierten Parametern neu erzeugt. Generator- und Migrations-Hashes stehen in `umgebung.json`; Bibliotheksversionen in `python_pakete.txt`.

Verwendet wurden Python 3.9.6, Faker 37.12.0 und NumPy 2.0.2. Diese Versionen unterscheiden sich von der früheren Linux-Analyse. Bei jedem Profil stimmen 15 von 16 CSV-Hashes mit den Nachweisen des Analysepakets überein; ausschließlich `customers.csv` weicht ab. Die aktuellen CSV-Dateien und SHA-256-Werte werden mitgeliefert. Die Bestände sind daher keine vollständig byteidentische Reproduktion des früheren Pakets.

Import: eine Transaktion, `COPY FROM STDIN`, anschließend `SET CONSTRAINTS ALL IMMEDIATE`, COMMIT und ANALYZE. Alle Originaltrigger, CHECK-, UNIQUE-, FK- und Exclusion-Constraints bleiben aktiv. Der erste Importversuch per serverseitigem Dateipfad scheiterte am Supabase-Recht `pg_read_server_files` und wurde zurückgerollt; `ergebnisse/import_vorversuch.log` dokumentiert ihn. Der erfolgreiche Import nutzte STDIN ohne zusätzliche Rechte.

## Messverfahren

Für jede der sieben Abfragen und jeden der drei Indexkandidaten: drei Messreihen mit jeweils fünf verworfenen Warmups und 30 gewerteten Ausführungen. Jede Ausführung nutzt `EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)`. SQL und Parameter bleiben pro Profil fest. Kunde, Lehrer, Gerät und Gerätetyp werden nach höchster Häufigkeit und eindeutigem Tie-Breaker gewählt. Datum und Zeitfenster entsprechen dem Paket.

Berichtet wird PostgreSQLs `Execution Time` einschließlich EXPLAIN-Instrumentierung und unmittelbarer Triggerkosten. Planung, Clientstart, Ergebnisübertragung und Anwendungsnetzwerk sind nicht Teil dieser Zahl. Das p95 wird pro Reihe linear interpoliert; der Bericht zeigt den Median der drei Reihenmediane beziehungsweise der drei p95-Werte. Einzelwerte und Pläne bleiben erhalten.

Indexkandidaten werden einzeln mit BEGIN angelegt und mit ROLLBACK entfernt. Eine gesonderte Ausführung derselben SELECT-Abfrage erzeugt einen SHA-256-Hash der CSV-Ergebniszeilen. Vorher und nachher müssen Hash und Zeilenanzahl identisch sein; alle 36 Vergleiche erfüllen dies.

Der Schreibtest führt eine zulässige Buchung mit expliziter negativer ID aus und rollt sie zurück. Gemessen wird mit und ohne Kundenhistorienindex. Diese Probe umfasst keinen Commit und keinen dauerhaften Transaktionsdurchsatz. Auch Negativtests verwenden explizite IDs, damit Sequenzen nicht durch `nextval()` fortgeschrieben werden.

Parallelität: pgbench führt Q1 ohne Kandidatenindex mit 1, 4 und 16 Clients aus, jeweils 30 Abfragen pro Client und drei Reihen. Angegeben werden Queries/s und mittlere Latenz, jeweils Median der drei Reihen. Parallele p95-Werte wurden nicht aufgezeichnet. Diese kurzen Läufe sind ein Microbenchmark, kein Dauerlasttest.

## Aussagegrenzen und Abschluss

Aufgewärmter Cache, feste Hotspot-Parameter, keine randomisierte A/B/A-Reihenfolge, kein kontrollierter Kaltcache-Versuch und keine Messung über eine produktive API. Die Geräteprofile skalieren überwiegend Ausrüstung und Rechnungen; die Buchungsanzahl bleibt konstant. Sie belegen keinen Million-Buchungen-Test.

Q7 aus dem Paket liefert im festen Novemberfenster in allen Profilen null Zeilen. Zusätzlich wurde pro Profil ein vorhandenes Belegungsintervall gewählt und mit fünf Warmups und 30 Messungen geprüft; der GiST-Index wird dabei tatsächlich genutzt. Diese Ergänzung ist separat ausgewiesen.

Die frühere dreifache Generator-/Offline-Messkampagne wurde nicht wiederholt. Die hier berichtete Integrität wurde in echtem PostgreSQL geprüft. Die Importdauer umfasst Clientaufruf, Datenübertragung über STDIN, Constraintprüfung, Commit und ANALYZE; sie ist keine reine serverinterne COPY-Zeit.

Am Ende wurden alle 16 Tabellenzahlen pro Profil, die 60 Originalindizes, das Fehlen experimenteller Indizes und aktive Trigger erneut geprüft. Rohdaten, Testdatenbanken und lokale Supabase-Instanz bleiben erhalten.
