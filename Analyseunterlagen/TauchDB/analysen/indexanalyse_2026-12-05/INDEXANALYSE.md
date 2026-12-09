# Indexanalyse der TauchDB

Stand: 05.12.2026 · Person 3 · T08, T11 und T12.

**Die Vollhistorie und die Liste offener Rechnungen profitieren deutlich von den getesteten B-Tree-Indizes. Der zusätzliche Kursindex hilft der bestehenden Aggregationsabfrage kaum. Zwei Rechnungsindizes sind klare Duplikate; drei zusammengesetzte Indizes der Ausrüstungsdetailtabellen sind weitere Redundanzen. GiST- und partielle UNIQUE-Indizes sichern Geschäftsregeln und bleiben erforderlich.**

Die folgenden Zahlen stammen aus neu ausgeführten lokalen Tests vom 05.12.2026. Sie gelten für synthetische Daten und warmen Cache. Der aktuelle Repo-Stand wurde mit `git pull --ff-only` geprüft: `main`, Commit `8db0b11f32f421f0cbf338e3e94dd54f498f4429`, bereits aktuell.

## Quellenstand und Messverfahren

| Vorhandener Ordner im ADT-Verzeichnis | Aussagekraft |
|---|---|
| `TauchDB_Portfolio3_Analysepaket` | Bericht vom 01.12.: ausgeführte Generator-/CSV-Tests, SQL- und Indexmessungen damals noch offen. |
| `TauchDB_Portfolio3_Analysepaket_2026-12-02 (1)` | Ausgeführte Cloud-Messungen auf Supabase Free und eigenem SQL-Datenbestand. Separater historischer Nachweis; kein Vergleich mit lokalen Zeiten in einer gemeinsamen Messreihe. |
| `SQL_Tests_2026-12-02` | Tatsächlich ausgeführte lokale PostgreSQL-Messungen für vier Profile. Bereits fünf Warmups und 30 Messungen je Reihe. |
| `TauchDB_Reproduzierbare_Testsets_2026-12-02` | Erweiterter Runner mit A/B/A und zusätzlichem Buchungsprofil. Bei Auslieferung serverseitig ungeprüft; jetzt auf allen fünf Profilen lokal ausgeführt. |

Die zwei [Repo-Migrationen](../../db/prisma/migrations) bilden die Grundlage. Die Schema-Datei des Testpakets unterscheidet sich von ihrer Verkettung ausschließlich durch das umschließende `BEGIN`/`COMMIT`. Alle 16 Tabellen, Constraints und Trigger bleiben aktiv.

**Umgebung:** PostgreSQL 17.11, ARM64, eigenes Docker-Compose-Projekt und Datenvolume pro Profil; Docker 29.9.2 mit 10 CPUs und 8.319.438.848 Byte RAM. PostgreSQL: `shared_buffers = 128 MiB`, `work_mem = 4 MiB`, `jit = on`, maximal 100 Verbindungen. Image: `postgres:17.11`, Digest `sha256:ff87138949ad9a46f32ff23bd6852b52ce024a13dffe9b4087be98292cdd3b4f`. Python 3.12.8 und die im Testpaket fixierten Bibliotheken.

**Hauptmessung für diesen Bericht:** drei A/B/A-Reihen je Index und Profil: A1 ohne Kandidat, B mit Kandidat innerhalb einer Transaktion, A2 nach `ROLLBACK`. Jede Variante erhält fünf verworfene Warmups und 30 gewertete `EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)`-Ausführungen. Pro Variante wird der Median der drei Reihenmediane angegeben. Als konservative Baseline dient der kleinere Wert aus A1 und A2. Alle drei Varianten liefern dieselben Ergebnis-Hashes und Zeilenanzahlen.

**Warmcache-Nachweis:** Alle **4.050 gewerteten A/B/A-Ausführungen** haben `Shared Read Blocks = 0`. Datenblöcke wurden dabei aus PostgreSQLs gemeinsamem Buffer-Cache bedient. Das ist kein Kaltcache- oder physischer Datenträgerbenchmark. Pro Profil lief jeweils nur ein Testserver; zwischen den Varianten wurde kein Cache geleert. Automatisch vorbereitete Treiberstatements sind in der ergänzenden A/B/A-Messung deaktiviert, damit kein Wechsel auf Generic Plans den Vergleich beeinflusst.

Die Tabellen berichten serverseitige **Execution Time**, einschließlich EXPLAIN-Instrumentierung. Planning Time, Client-/Netzwerklatenz und Commitdauer sind darin nicht enthalten. Die zusätzlichen Standardbenchmarks des Pakets messen dagegen überwiegend Clientzeit einschließlich Ergebnisabruf; diese Zahlen werden separat gehalten.

| Profil | Gesamtzeilen | Buchungen | Rechnungen |
|---|---:|---:|---:|
| Standard 29k | 29.462 | 4.401 | 5.350 |
| Geräte 100k | 100.001 | 4.401 | 20.774 |
| Betrieb 157k | 156.778 | 27.671 | 32.397 |
| Geräte 1 Mio. | 1.000.004 | 4.401 | 217.004 |
| Buchungsprofil | 302.698 | 111.197 | 87.393 |

Damit prüft erst das zusätzliche Buchungsprofil die Historie mit mehr als 100.000 Buchungen. Der Name `betrieb_100k_buchungen` bezeichnet ein Zielprofil; tatsächlich entstanden 111.197 Buchungen.

## T08 Nutzen der drei Indexkandidaten

![Beschleunigung der drei Indexkandidaten unter lokalem warmem Cache](indexnutzen.png)

### Kundenhistorie über alle Buchungsstatus

```sql
CREATE INDEX ix_analysis_history
ON bookings (customer_id, booked_at DESC, id DESC);
```

Die Abfrage filtert nach Kunde und liefert dessen neueste 50 Buchungen, einschließlich Stornierungen. Der Index verbindet den Kundenfilter mit der gewünschten Sortierreihenfolge. In den gemessenen Plänen wählt PostgreSQL einen Bitmap Index Scan mit anschließendem Heap-Zugriff und kleiner Sortierung. Der Gewinn entsteht hier vor allem dadurch, dass die gesamte Buchungstabelle nicht mehr gescannt wird. Eine vollständig entfallene Sortierung ist für diese Messungen nicht belegt.

| Profil | Ohne Index, konservativ [ms] | Mit Index [ms] | Ersparnis [ms] | Faktor | Speicher [KiB] |
|---|---:|---:|---:|---:|---:|
| Standard 29k | 0,0740 | 0,0050 | 0,0690 | 14,80× | 192 |
| Geräte 100k | 0,0860 | 0,0050 | 0,0810 | 17,20× | 192 |
| Betrieb 157k | 0,5270 | 0,0060 | 0,5210 | 87,83× | 1.112 |
| Geräte 1 Mio. | 0,0870 | 0,0050 | 0,0820 | 17,40× | 192 |
| 111.197 Buchungen | 2,1185 | 0,0110 | 2,1075 | 192,59× | 4.424 |

**Entscheidung:** sinnvoll bei regelmäßig abgerufener Vollhistorie. Zeigt die Anwendung ausschließlich nicht stornierte Buchungen, bedienen vorhandene partielle UNIQUE-Indizes den Kundenfilter bereits. Die ergänzende Abfrage mit `booking_status <> 'cancelled'` benötigt ohne neuen Index nur **0,005 bis 0,010 ms**; der Plan verwendet `bookings_active_trip_key` und eine kleine Sortierung. Diese aktive Liste hat eine andere fachliche Bedeutung als die Vollhistorie und darf sie nicht einfach ersetzen.

Die vorhandenen Schlüssel `(customer_id, session_id)` beziehungsweise `(customer_id, trip_id)` ersetzen umgekehrt keinen allein auf Session oder Trip beginnenden Index für Belegungszählungen. Die Reihenfolge der Indexspalten beeinflusst den nutzbaren Suchbereich. [PostgreSQL: mehrspaltige Indizes](https://www.postgresql.org/docs/17/indexes-multicolumn.html).

### Geplante Kurstermine mit Buchungsaggregation

```sql
CREATE INDEX ix_analysis_sessions
ON course_sessions (start_at, id)
WHERE status = 'planned';
```

| Profil | Ohne Index [ms] | Mit Index [ms] | Ersparnis [ms] | Speicher [KiB] |
|---|---:|---:|---:|---:|
| Standard 29k | 0,3830 | 0,3805 | 0,0025 | 16 |
| Geräte 100k | 0,3950 | 0,3945 | 0,0005 | 16 |
| Betrieb 157k | 2,3460 | 2,2725 | 0,0735 | 56 |
| Geräte 1 Mio. | 0,3970 | 0,3985 | −0,0015 | 16 |
| 111.197 Buchungen | 9,7355 | 9,3750 | 0,3605 | 160 |

Der Index wird in den kleinen Profilen gar nicht gewählt. In den beiden Betriebsprofilen hilft er beim Terminfilter, aber der Scan über bestätigte Buchungen sowie Join, Aggregation und abschließende Sortierung bleiben bestehen. Selbst bei 111.197 Buchungen beträgt die Verkürzung nur rund **3,7 %**; für kleine Unterschiede wird kein statistischer Signifikanznachweis beansprucht.

**Entscheidung:** für die unveränderte Q2 keine prioritäre Indexmigration. Zuerst die Arbeit der Abfrage verringern, etwa durch Auswahl der ersten 50 Termine vor der Buchungsaggregation, sofern die Auswahl nicht von Belegung oder `HAVING` abhängt. Ein späterer Indexvergleich muss genau diese geänderte Abfrage prüfen. Der Effekt der Umschreibung hängt vom Datenprofil und gewählten Zeitfenster ab.

### Offene und überfällige Rechnungen

```sql
CREATE INDEX ix_analysis_unpaid
ON invoices (due_at, id)
WHERE paid_at IS NULL;
```

| Profil | Ohne Index [ms] | Mit Index [ms] | Ersparnis [ms] | Faktor | Speicher [KiB] |
|---|---:|---:|---:|---:|---:|
| Standard 29k | 0,2260 | 0,0200 | 0,2060 | 11,30× | 72 |
| Geräte 100k | 0,5740 | 0,0220 | 0,5520 | 26,09× | 160 |
| Betrieb 157k | 0,6235 | 0,0230 | 0,6005 | 27,11× | 368 |
| Geräte 1 Mio. | 4,9240 | 0,0240 | 4,9000 | 205,17× | 1.224 |
| 111.197 Buchungen | 1,2545 | 0,0220 | 1,2325 | 57,02× | 1.200 |

Der vorhandene Index `invoices_paid_at_due_at_idx` kann offene Rechnungen finden. Der Kandidat enthält nur unbezahlte Rechnungen und unterstützt zusätzlich die vollständige Reihenfolge `ORDER BY due_at, id`. Der neue Plan ist ein Index Scan mit `LIMIT 100`, ohne nachgelagerte Sortierung. Im alten lokalen Millionprofil mussten mit dem Bestandsindex noch 53.669 passende Indexeinträge verarbeitet werden; der neue Zugriff kann früh nach 100 Ergebnissen enden.

**Entscheidung:** der stärkste Kandidat für eine häufig verwendete Offene-Posten-Liste. Er ersetzt den breiteren Bestandsindex nicht für alle möglichen Zahlungsabfragen. Ein partieller Index ist nur anwendbar, wenn die Abfrage sein Prädikat einschließt; bezahlt/ungezahlt und die reale SQL-Form müssen passen. [PostgreSQL: partielle Indizes](https://www.postgresql.org/docs/17/indexes-partial.html).

### GiST und weitere bestehende Indizes

`equipment_allocations_no_overlap` verbindet `equipment_id` und `tstzrange(start_at,end_at,'[)')` in einem partiellen GiST-Index für nicht stornierte Belegungen. Er dient zugleich dem Exclusion-Constraint gegen zeitliche Doppelbelegung. Der Negativtest N06 bestätigt diese Absicherung auf allen fünf Profilen. Dasselbe Grundprinzip gilt für Lehrerbelegungen und Zertifikatsintervalle. [PostgreSQL: Range-Indizes und Exclusion-Constraints](https://www.postgresql.org/docs/17/rangetypes.html#RANGETYPES-INDEXING).

Die aktuelle positive Geräteabfrage liefert pro Profil eine Belegung in **0,003 bis 0,004 ms**. Für diese wenigen Belegungen pro ausgewähltem Gerät wählt PostgreSQL den vorhandenen B-Tree `equipment_allocations_equipment_id_idx` mit nachfolgendem Intervallfilter. Die positiven Tests vom 02.12. verwendeten bei anderen konkreten Parametern GiST. **Beide Zugriffswege können sinnvoll sein; ein schneller B-Tree-Plan rechtfertigt keine Entfernung des GiST-Constraints.**

Weitere Einordnung: Der B-Tree `(instructor_id,start_at)` bedient Lehrerkalender, der GiST-Index prüft Überschneidungen; ihre Aufgaben unterscheiden sich. Q5 aggregiert fast den gesamten Rechnungszeitraum. Hier ist ein sequenzieller beziehungsweise paralleler Scan plausibel; der Nutzen eines zusätzlichen `issued_at`-Index ist mit diesen Tests nicht nachgewiesen. Ein ungenutzter Index in einem einzelnen Plan ist noch kein überflüssiger Index.

## T11 A/B/A und Parallelität

Die Rückkehr zu A2 trennt den Indexeffekt von einem bloßen Aufwärmeffekt. Beispiele der neuen Messung:

| Abfrage und Profil | A1 [ms] | B [ms] | A2 [ms] |
|---|---:|---:|---:|
| Vollhistorie, 111.197 Buchungen | 2,1195 | 0,0110 | 2,1185 |
| Offene Rechnungen, Geräte 1 Mio. | 4,9710 | 0,0240 | 4,9240 |
| Kursbelegung, 111.197 Buchungen | 9,7480 | 9,3750 | 9,7355 |

Die vollständigen A1-/B-/A2-Werte stehen in [messwerte.csv](messwerte.csv). Die Reihenfolge ist fest A/B/A, nicht randomisiert. Je Variante werden bereits Warmups ausgeführt; A1 ist also ebenfalls eine warme Baseline.

Auch die vorhandenen Python-Paralleltests und jeweils drei pgbench-Reihen mit 1, 4 und 16 Clients wurden auf allen fünf Profilen ausgeführt. Diese kurzen Hotspot-Tests verwenden einen festen Kunden und den ursprünglichen Indexbestand. Sie sind **kein paralleler A/B-Vergleich mit/ohne Kandidatenindex** und belegen keinen indexbedingten TPS-Gewinn. Aussagen über nachhaltige Last, Anwendungsrollen oder API-Latenzen lassen sich daraus nicht ableiten.

## T12 Redundanzen und Indexkosten

### Zwei klare Duplikate bei Rechnungen

| Entfernbarer zusätzlicher Index | Bereits vorhandener Index mit demselben Suchschlüssel |
|---|---|
| `invoices_booking_id_idx` | `invoices_booking_id_key`, UNIQUE auf `booking_id` |
| `invoices_rental_id_idx` | `invoices_rental_id_key`, UNIQUE auf `rental_id` |

Die UNIQUE-Indizes unterstützen ebenfalls die Suche und sichern zusätzlich „höchstens eine Rechnung pro Buchung/Miete“. Die normalen Indizes fügen keinen neuen Suchschlüssel hinzu. Beide normalen Indizes ließen sich in jeder lokalen Testdatenbank **ohne CASCADE innerhalb einer Transaktion entfernen**; alle sieben Geschäftsabfragen lieferten weiterhin identische Ergebnisse. Anschließend wurden sie durch `ROLLBACK` wiederhergestellt. [PostgreSQL: UNIQUE-Indizes und doppelte Indizierung](https://www.postgresql.org/docs/17/indexes-unique.html).

**Empfehlung:** Diese beiden normalen Indizes sind die ersten Bereinigungskandidaten. Bei Umsetzung auch die entsprechenden `@@index`-Einträge im Prisma-Modell entfernen und eine neue Migration erstellen, damit sie bei späteren Änderungen nicht erneut entstehen. Die UNIQUE-Indizes erhalten.

### Drei weitere strukturelle Redundanzen

In `equipment_rentals`, `equipment_assignments` und `equipment_maintenance` existieren jeweils `UNIQUE(allocation_id)` und `UNIQUE(allocation_id, allocation_type)`. Die Eindeutigkeit von `allocation_id` erzwingt bereits die Eindeutigkeit des Paares. Der Typ ist außerdem durch `NOT NULL` und einen festen CHECK-Wert abgesichert.

Die drei zusammengesetzten Indizes `*_allocation_id_allocation_type_key` ließen sich ebenfalls ohne CASCADE entfernen; die sieben Abfrageergebnisse blieben gleich. Sie sind weitere Bereinigungskandidaten, sofern keine ORM-Abfrage explizit den zusammengesetzten Unique-Selektor benötigt. Vor einer tatsächlichen Migration muss dieser Anwendungsgebrauch geprüft werden.

**Davon zu unterscheiden:** `equipment_allocations_id_allocation_type_key` auf der Elterntabelle wird von den typgebundenen Fremdschlüsseln referenziert. Dieser Index bleibt trotz vorhandenem Primärschlüssel auf `id` erforderlich für die aktuelle FK-Definition.

`customers_email_key` und `customers_email_lower_key` sind dagegen **keine identischen Suchindizes**: `email` und `lower(email)` unterstützen verschiedene SQL-Ausdrücke. Die kleingeschriebene Eindeutigkeit macht die reine Eindeutigkeitsregel des normalen E-Mail-Index unter der bestehenden Textsemantik zwar stärker abgesichert; normale Gleichheitssuchen und Prisma-Abhängigkeiten können den ursprünglichen Index weiterhin benötigen. Entsprechend bei `instructors`. Ohne Prüfung der tatsächlichen E-Mail-Abfragen wird keine Entfernung empfohlen.

### Speicherbilanz

KiB = 1.024 Byte. Die Zahlen sind tatsächlich gemessene Indexrelationen, einschließlich ihrer Seiten, ohne hypothetische Einsparung durch Kompression oder andere Datenverteilung.

| Profil | Q1 zusätzlich [KiB] | Q4 zusätzlich [KiB] | Zwei Rechnungsduplikate einsparbar [KiB] | Netto Q1 + Q4 − Duplikate [KiB] | Drei Detailredundanzen zusätzlich einsparbar [KiB] |
|---|---:|---:|---:|---:|---:|
| Standard 29k | 192 | 72 | 224 | +40 | 128 |
| Geräte 100k | 192 | 160 | 928 | −576 | 672 |
| Betrieb 157k | 1.112 | 368 | 1.208 | +272 | 560 |
| Geräte 1 Mio. | 192 | 1.224 | 9.928 | −8.512 | 7.480 |
| 111.197 Buchungen | 4.424 | 1.200 | 2.752 | +2.872 | 560 |

Im Millionprofil sparen allein die beiden Rechnungsduplikate **9,70 MiB**. Mit den drei Detailredundanzen wären es insgesamt **17,00 MiB**. Q1 und Q4 zusammen hinzuzufügen und nur die beiden klaren Rechnungsduplikate zu entfernen würde dort netto etwa **8,31 MiB weniger Indexspeicher** benötigen. Dies ist eine Speicherrechnung, kein Nachweis kompensierter Schreibkosten: Die Indizes betreffen unterschiedliche Tabellen und Schreibvorgänge.

### Aufbau und laufende Schreibkosten

Der Historienindex benötigte beim warmen transaktionalen Aufbau je nach Profil etwa **0,78 bis 21,74 ms**, der Rechnungsindex **0,58 bis 11,56 ms**; jeweils Median aus drei Reihen. Das ist kein produktiver `CREATE INDEX CONCURRENTLY`-Benchmark.

Jede zusätzliche Struktur kann INSERT/DELETE sowie indexrelevante UPDATEs verteuern, WAL erzeugen und Cache sowie Wartung beanspruchen. Der Historienindex betrifft sämtliche Buchungen. Der Rechnungsindex enthält nur unbezahlte Rechnungen; Zahlung und damit der Wechsel aus dem Prädikat verursacht ebenfalls Indexpflege. Doppelte Rechnungsindizes erzeugen Pflegeaufwand ohne zusätzlichen fachlichen Suchschlüssel.

Die mitgelieferte Einzelbuchungsprobe ergab im neuen Buchungsprofil **0,06983 ms ohne** und **0,07410 ms mit Historienindex**. Das sind Clientmediane zurückgerollter Einzel-INSERTs, ohne Commit; diese Probe verwirft selbst keine gesonderten Schreib-Warmups. Kleine Abweichungen bis hin zu einer minimal schnelleren Indexvariante in einem Profil zeigen, dass daraus keine belastbare allgemeine Schreibstrafe abgeleitet werden kann. Die Kosten des partiellen Rechnungsindex und die Schreibersparnis nach Duplikatentfernung wurden nicht isoliert gemessen.

Eine spätere Wirtschaftlichkeitsrechnung braucht reale Aufruf- und Änderungszahlen: Zahl der passenden Leseaufrufe × gesparte Zeit, gegenüber Änderungszahl × gemessene zusätzliche Schreibzeit sowie Aufbau und Wartung. Beispiel: 1.000 Vollhistorienabrufe sparen im Buchungsprofil etwa **2,11 Sekunden summierte serverseitige Laufzeit**. Ein Geldbetrag, dauerhafter Durchsatzgewinn oder Break-even ist damit noch nicht belegt.

## Entscheidung für Person 3

| Maßnahme | Entscheidung |
|---|---|
| Zwei normale Rechnungs-FK-Indizes neben UNIQUE | Bereinigung priorisieren; gleiche Suchschlüssel, messbarer Speicherbedarf. |
| Vollhistorienindex | Bei regelmäßig verwendeter Historie aller Status ergänzen; aktive Liste vorher vom Bedarf unterscheiden. |
| Partieller Index auf offene Rechnungen | Für häufige Q4 ein starker Kandidat; Zahlungs-UPDATEs zusätzlich prüfen. |
| Partieller Kursindex | Für die aktuelle Aggregationsabfrage zurückstellen; zuerst Query verbessern. |
| Drei zusammengesetzte Detailindizes | Strukturell redundant; ORM-Selektoren vor Bereinigung prüfen. |
| GiST-Exclusion- und aktive UNIQUE-Indizes | Geschäftsregeln erhalten, auch wenn ein einzelner SELECT einen anderen Zugriff wählt. |
| Weitere Indizes für Q5 oder pauschale Abdeckung aller Spalten | Durch die vorliegenden Workloads nicht begründet. |

**Vortragskern:** „Ein Index hilft, wenn er die tatsächlich teure Arbeit reduziert. Bei der Vollhistorie ersetzt er den Tabellenscan, bei offenen Rechnungen ermöglicht er eine geordnete Top-100-Suche. Beim Kurs bleibt die Aggregation teuer. Gleichzeitig bezahlen wir jeden zusätzlichen Index mit Speicher und Pflege. Deshalb zuerst echte Duplikate bereinigen, gezielt Q1 und Q4 optimieren und die Indizes für Geschäftsregeln beibehalten.“

## Nachweise und erneute Ausführung

Alle fünf Profile bestehen je 12 Integritäts- und 9 Negativtests: insgesamt **60 + 45 Prüfungen**. Alle 45 A/B/A-Reihen liefern gleiche Ergebnisse. Nach Abschluss haben alle Profile unveränderte Tabellenzahlen, dieselben 60 Originalindexdefinitionen und keine verbleibenden Experimentindizes. Die Testserver wurden ohne Datenlöschung gestoppt; ihre Volumes bleiben erhalten. Es wurde keine fachliche Schemaoptimierung dauerhaft angewandt.

Bei der ersten Ausführung wurde ein Runnerfehler sichtbar: Semikolons in Ganzzeilenkommentaren wurden vor deren Entfernung als SQL-Trenner interpretiert. `scripts/suite.py` entfernt solche Kommentare jetzt vor dem Zerlegen der einfachen Test-SQL. Neun echte SQLSTATE-Prüfungen und zwei zusätzliche Regressionstests bestätigen die Korrektur. Das Datenbankschema wurde dafür nicht verändert. Diese Hilfsfunktion ist bewusst kein allgemeiner Parser für Funktionskörper oder SQL mit Semikolons in Literalen.

- [Messwerte aller 15 Profil-/Indexvergleiche](messwerte.csv)
- [Indexkosten und Speicherbilanz](indexkosten.csv)
- [Prüfergebnisse, Rohdatenpfade und SHA-256-Nachweise](nachweise.json)
- [Grafik als SVG](indexnutzen.svg) und [Plotquelle](plot.py)
- Rohmessungen im ADT-Ordner: `TauchDB_Reproduzierbare_Testsets_2026-12-02/results/<profil>/indexanalyse_warm_2026-12-05.json`; darin Einzelzeiten, Blockstatistiken, vollständige Pläne, Ergebnis-Hashes, Indexinventar und Rollbackkontrollen.
- Standardbenchmark, Query-Rewrites und Paralleltests: `results/<profil>/benchmark_20261205*/` sowie `pgbench_concurrency.csv`.

Erneuter vollständiger Lauf aus dem Testpaket, bei laufendem Docker Desktop:

```bash
./run.sh standard_29k all --rounds 3 --reps 30 --warmup 5
docker compose -p tauchdb_tests_standard_29k run --rm --no-TTY runner \
  python scripts/indexanalyse.py --profile standard_29k
python3 scripts/test_suite_sql.py
docker compose -p tauchdb_tests_standard_29k stop db
```

Für die übrigen Profile beide Profilnamen entsprechend ersetzen. Das ergänzende Skript schreibt beim erneuten Aufruf dieselbe datierte Ergebnisdatei; für eine neue Messkampagne vorher archivieren oder einen neuen Ausgabepfad vorsehen.

Die Daten sind synthetisch, Kundenparameter fest und Lehrerbelegungen ungleich verteilt. RLS-Anwendungsrollen, Kaltcache, dauerhafte Schreiblast, Commit-/WAL-Mehrkosten und paralleler Index-A/B-Durchsatz bleiben eigenständige Untersuchungen. `pg_stat_user_indexes` ist zudem abhängig vom Beobachtungszeitraum und Stats-Reset; ein kleiner Zähler allein begründet keine Löschung.
