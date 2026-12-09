# TauchDB / DiveManager
## Portfolio 3 – Performanceanalyse, Lastprofile und wirtschaftliche Optimierungsentscheidungen

**Analysezeitpunkt:** 01.12.2026  
**Projekt:** Advanced Databases – TauchDB  
**Ergebnisstatus:** Code- und Schema-Audit + **ausgeführte lokale Generator-/CSV-Tests**; PostgreSQL-Messprogramm erstellt, aber **kein PostgreSQL-Server für die Ausführung verfügbar**  
**Quellenstand:** [`ADT-2026/TauchDB`, `main`, Commit `8db0b11`](https://github.com/ADT-2026/TauchDB/commit/8db0b11f32f421f0cbf338e3e94dd54f498f4429) (25.11.2026); Generator aus der vom Team übergebenen ZIP-Kopie `weitere_datenbankfunktionen`, Archivstand `fcb0a650` (24.11.2026).

> **Wichtig zur wissenschaftlichen Aussagekraft:** Alle als „gemessen“ bezeichneten Zeiten beziehen sich auf die **Python-Generierung bzw. separate Offline-Validierung**, nicht auf PostgreSQL-Import, SQL-Laufzeiten oder Indexeffekte. Kein Index-Speedup und keine Datenbankimportdauer wurde erfunden oder aus einer anderen Datenbank-Engine abgeleitet. PostgreSQL-Integration und Workload-Benchmark sind in dieser Ausführungsumgebung noch **offen**.

---

## 1. Management Summary

TauchDB verfügt bereits über einen umfangreichen relationalen PostgreSQL-Entwurf: 16 Fachtabellen, Fremdschlüssel, CHECK-/UNIQUE-Constraints, GiST-Exclusion-Constraints und Trigger für fachliche Regeln. Die aktuelle Struktur ist für einen sinnvollen Optimierungsvergleich **nicht ungeeignet oder unindiziert**. Das Projekt profitiert eher von einer präzisen Workload-Analyse als von möglichst vielen zusätzlichen Indizes.

**Sechs zentrale Befunde:**

1. Der Generator erzeugte in dieser Umgebung **29.462**, **100.001**, **156.778** und **1.000.004** Zeilen; alle vier Bestände bestanden die implementierte unabhängige CSV-Validierung. Bei identischem Code, Seed und Bibliotheksstand waren die 16 CSV-Dateien über Wiederholungen byteidentisch.
2. Die Generierungszeiten (Median aus je drei Läufen) lagen bei **0,427 s**, **0,851 s**, **1,558 s** und **5,731 s**. Die Erzeugung selbst ist für Portfolio 3 daher kein offensichtlicher Engpass.
3. Die Million-Zeilen-Konfiguration enthält nur **4.401 Buchungen und 400 Veranstaltungen**; **76,75 %** der Zeilen entfallen auf fünf Tabellen der Ausrüstungskette. Sie ist für Geräte-/Rechnungsabfragen interessant, aber **kein guter Stress-Test für Kursbuchungen**.
4. Der Generator verteilt 400 Veranstaltungen lediglich auf **4 von 80 Tauchlehrern**. Selbst im auf 2.500 Veranstaltungen skalierten Betriebsprofil werden nur **11 von 180 Lehrern** genutzt. Diese Konzentration verfälscht Verfügbarkeits- und Nebenläufigkeitstests.
5. Aus dem SQL-Schema folgen unmittelbar sinnvolle **Indexhypothesen**, besonders zur Buchungshistorie; gleichzeitig bestehen bereits geeignete Indizes, darunter `(paid_at, due_at)` für Rechnungen und GiST-Indizes für Zeitüberschneidungen. **Zwei Rechnungsindizes sind gegenüber UNIQUE-Indizes redundant** und verursachen vermeidbaren Speicher-/Schreibaufwand.
6. **Die entscheidende Datenbankmessung fehlt noch:** Es gibt in der aktuellen Ausführungsumgebung weder `postgres`/`psql` noch einen erreichbaren Paketserver. Eine PostgreSQL-Instanz des Teams wurde absichtlich nicht kontaktiert. Deshalb liegen keine belastbaren realen `EXPLAIN ANALYZE`-Zeiten, COPY-Importzeiten oder Transaktionsdurchsätze vor.

**Vorläufige Empfehlung:** Zuerst repräsentativere Lastprofile erzeugen, die Originalmigrationen in einer isolierten Datenbank anwenden und die tatsächlichen Ausführungspläne messen. Danach maximal ein bis drei begründete Index- oder Query-Optimierungen auswählen. **Partitionierung, Denormalisierung und ein grundlegender Umbau des Modells sind derzeit nicht wirtschaftlich zu rechtfertigen.**

## 2. Untersuchungsgegenstand und Nachvollziehbarkeit

### 2.1 Analysierte Projektartefakte

- [`README.md`](https://github.com/ADT-2026/TauchDB/blob/8db0b11f32f421f0cbf338e3e94dd54f498f4429/README.md): Architektur, Zielsetzung und bestehende Einschränkungen.
- [`db/prisma/schema.prisma`](https://github.com/ADT-2026/TauchDB/blob/8db0b11f32f421f0cbf338e3e94dd54f498f4429/db/prisma/schema.prisma): Relationen, Typen und Prisma-Indizes.
- [`Initialmigration`](https://github.com/ADT-2026/TauchDB/blob/8db0b11f32f421f0cbf338e3e94dd54f498f4429/db/prisma/migrations/20261109154332_init/migration.sql): Tabellen, FKs, Baseline-Indizes.
- [`Constraint-/Trigger-Migration`](https://github.com/ADT-2026/TauchDB/blob/8db0b11f32f421f0cbf338e3e94dd54f498f4429/db/prisma/migrations/20261109154333_constraints/migration.sql): Geschäftsregeln, partielle Indizes, Exclusion-Constraints und RLS.
- [`seed.sql`](https://github.com/ADT-2026/TauchDB/blob/8db0b11f32f421f0cbf338e3e94dd54f498f4429/db/prisma/seed.sql), [`tests.sql`](https://github.com/ADT-2026/TauchDB/blob/8db0b11f32f421f0cbf338e3e94dd54f498f4429/db/prisma/tests.sql), Shell-Skripte, Prisma-Konfiguration, Supabase-Konfiguration sowie der separate korrigierte KI-SQL-Datensatz (578 Zeilen) und dessen Validierung.
- Generator `tauchdb_generator_v3.py`, `inspect_dataset.py`, `requirements.txt` und ausgelieferter 29k-Bestand aus der letzten übergebenen ZIP-Datei. SHA-256 Generator: `cf118fac62de817c0f574d982e1e1dfd49208c2dc018ff07e4391255b4e744d3`.

Im Repository sind außerdem automatisch eingebundene Prisma-Agentenreferenzen in mehrfachen Verzeichnissen abgelegt. Für die Performancebewertung wurde die **anwendungs- und datenbankrelevante Implementierung** geprüft; diese duplizierten Referenzdateien sind keine zusätzliche Implementierung der TauchDB.

### 2.2 Technische Testumgebung

- **Offline-Laufzeitumgebung:** Debian 13 / Linux x86_64, Python 3.13.5, Faker 40.1.2, NumPy 2.3.5, tqdm 4.67.3, python-dotenv 1.2.2.
- **Isolierung:** Neue Verzeichnisse unter `/mnt/data/Portfolio3_TauchDB`; keine Änderungen an GitHub, keine Verbindungsversuche zur bestehenden Supabase-Instanz.
- **Zeitmessung:** `generation_seconds` im Manifest misst die Ausführung von `generate()`, einschließlich CSV-Ausgabe, aber ohne Python-/Bibliotheksimport, separate Offline-Prüfung oder Datenbankimport.
- **Reproduzierbarkeit:** Pro Profil drei vollständige Generatorausführungen mit `--seed 42`; Vergleich aller 16 CSV-Dateien gegen den ersten Durchgang per SHA-256.
- **Validierung:** Originalskript `inspect_dataset.py` einmal pro Profil gegen die 16 CSV-Tabellen; bei der größten Datenmenge zusätzlich separater Zeit-/Speicheraufruf.
- **Nicht vorhanden:** PostgreSQL-Server, Docker-Engine und der Python-Datenbanktreiber `psycopg` in dieser Ausführungsumgebung. Die Originaldatenbankmodi wurden deshalb nicht ausgeführt.

## 3. Ausgeführte Tests und Messwerte

### 3.1 Datenprofile und Generatorzeiten

| Testprofil | Gesamtzeilen | Kunden | Buchungen | Kurs-/Triptermine | Geräte | Generator-Median, 3 Läufe | CSV-Größe |
|---|---:|---:|---:|---:|---:|---:|---:|
| Standard | 29.462 | 5.000 | 4.401 | 400 | 1.000 | **0,427 s** | 1,74 MiB |
| Geräteorientiert 100k | 100.001 | 5.000 | 4.401 | 400 | 7.375 | **0,851 s** | 6,32 MiB |
| Betriebsorientiert | 156.778 | 20.000 | 27.671 | 2.500 | 6.000 | **1,558 s** | 9,51 MiB |
| Geräteorientiert 1 Mio. | 1.000.004 | 5.000 | 4.401 | 400 | 89.252 | **5,731 s** | 66,40 MiB |

Die vollständigen Einzelwerte (`0,427/0,453/0,426`, `0,851/0,800/0,860`, `1,686/1,509/1,558`, `5,983/5,731/5,464` Sekunden) befinden sich in `generation_repeat_results.json`. Die Startkosten des Python-Prozesses werden durch den Manifestwert nicht erfasst; sie fallen bei vielen kurzen Aufrufen verhältnismäßig stärker ins Gewicht.

![Gemessene Generatorzeiten](plots/generator_laufzeiten.png)

**Ergebnis:** Die Python-Generierung skaliert in diesen vier Szenarien ausreichend schnell. Das Datenprofil wird jedoch mitverändert; aus den Zeiten lässt sich daher **keine asymptotische Komplexitätsklasse** ableiten. Vor allem darf die sehr schnelle CSV-Ausgabe nicht als Aussage über Import- oder Abfragegeschwindigkeit in PostgreSQL benutzt werden.

### 3.2 Offline-Validierung und Ressourcenbedarf

| Profil | Offline-Prüfoperationen | Befund | Validierungszeit | Max. RSS der Validierung |
|---|---:|---|---:|---:|
| Standard | 67.553 | 0 Fehler | 0,90 s | ca. 120 MiB |
| 100k Geräte | 271.665 | 0 Fehler | 1,24 s | ca. 190 MiB |
| 157k Betrieb | 400.084 | 0 Fehler | 1,57 s | ca. 240 MiB |
| 1 Mio. Geräte | 2.873.237 | 0 Fehler | **5,46 s** | **ca. 1.037 MiB** |

*Die Prüfoperationen sind Wiederholungen von Regeln pro Datensatz, nicht ebenso viele unabhängige Testfälle. Der Validator liest sämtliche Tabellen in Listen und erstellt zusätzliche Dictionaries; deshalb ist sein Speicherbedarf deutlich höher als der des CSV-Generators.*

**Bewertung:** Für ca. eine Million Zeilen noch nutzbar. Ein streamingbasierter Validator ist erst sinnvoll, wenn wesentlich größere Datenbestände oder restriktivere Arbeitsspeicherziele vorgesehen sind. Für das aktuelle Hochschulportfolio wäre eine vollständige Neuentwicklung dieses Validators eher **geringer Zusatznutzen bei mittlerem Aufwand**.

### 3.3 Reproduzierbarkeit

Alle 16 CSV-Dateien waren in beiden weiteren Wiederholungsläufen pro Profil **byteidentisch**. Beim Vergleich mit dem 29k-Bestand aus dem ursprünglichen ZIP stimmten dagegen **15 von 16** Dateien überein; Unterschiede betrafen `customers.csv`. Naheliegende Ursache ist die nicht exakt eingefrorene Faker-Version beziehungsweise die zugehörigen Locale-Daten. Die `requirements.txt` verwendet Versionsintervalle, keine vollständige Lock-Datei.

**Folge:** Derselbe Seed alleine garantiert keine *plattformübergreifend und paketversionsunabhängig* identischen Daten. Für wissenschaftlich wiederholbare Benchmarks Paketstände archivieren und die erzeugten CSVs samt SHA-256-Hashes als unveränderliche Testartefakte verwenden.

### 3.4 Grenzwerttest

Der aktuelle Generatorstand scheitert mit `--customers 20 --instructors 2 --sessions 8 --trips 4 --equipment 8 --years 2 --seed 42` reproduzierbar an `ValueError: Sample larger than population or is negative`. Die Sonderbehandlung für ein vollständig belegtes Event verlangt gelegentlich mehr Kunden als qualifiziert verfügbar sind. Der Fehler liegt im unveränderten Stand `weitere_datenbankfunktionen` und war bereits in einer getrennten Testkopie mit einem begrenzenden `min(capacity, len(candidates))` vermeidbar. Er sollte **vor** weitergehenden Automatisierungstests behoben werden. Die Quell-Datei im Repository wurde nicht geändert.

## 4. Repräsentativität der Massendaten – derzeit das größte Problem

![Zeilenverteilung der Testprofile](plots/lastprofil_anteile.png)

Im Million-Zeilen-Profil entfallen **76,75 %** aller Datensätze auf `equipment`, `equipment_allocations`, `equipment_rentals`, `equipment_assignments` und `equipment_maintenance`. Es gibt **89.252 Geräte bei nur 5.000 Kunden**. Das ist ein technisch brauchbarer Stresstest für gerätebezogene Indizes, aber kein typischer Lasttest einer Tauchschul-Buchungsanwendung.

### 4.1 Tauchlehrerplanung ist stark verzerrt

![Auslastung der Instructor-Stammdaten](plots/instructor_nutzung.png)

- Standardprofil: **4 von 80** Lehrern erhalten mindestens eine Veranstaltung.
- Betriebsprofil: **11 von 180** Lehrern erhalten mindestens eine Veranstaltung.
- Ursache im Generator: Für jeden Zeitslot wird stets der erste zeitlich freie Lehrer ab ID 1 gesucht. Die Zuteilung ist deterministisch, aber kein realistisches Scheduling über alle Tauchlehrer.

**Auswirkung:** Bei Indexmessungen nach `instructor_id` werden einige wenige Hotspots und überwiegend leere IDs geprüft. Ein Benchmark zur Parallelität könnte die tatsächliche Lastverteilung einer Tauchschule stark verzerren. Vor einem realistischen Buchungs-/Planungsbenchmark empfiehlt sich eine gewichtete oder gleichmäßigere Auswahl freier, aktiver Lehrer.

### 4.2 Historische und fachliche Datenqualität

- Im 1-Mio.-Profil besitzen **alle 3.537 als `defective` markierten Geräte** mindestens eine historische Allocation. Das ist nicht automatisch unzulässig; ein späterer Defekt wäre plausibel, doch die Zustandsänderung ist **nicht datiert**.
- Für **kein** generiertes Gerät ist `retired_at` gesetzt. Tests für die Ausmusterung und entsprechende Selektivität sind somit nicht repräsentativ.
- Der Generator schreibt für `customers` keine `created_at`-Spalte. Bei einem frischen Import vergibt PostgreSQL deshalb den **Importzeitpunkt** als Erstellungsdatum, obwohl viele `bookings.booked_at` und Rechnungsausgaben historisch davor liegen. Diese Inkonsistenz wird vom Offline-Validator nicht geprüft.
- Der Standardstichtag des ZIPs ist `2026-11-22`; bereits wenige Tage später können ursprünglich als `planned` markierte Veranstaltungen in der Vergangenheit liegen. Das ist bei einem festen historischen Snapshot dokumentierbar, für eine Simulation zum jeweiligen Ausführungstag aber nicht ideal.

**Priorisierte Datenkorrektur:** `created_at` explizit und zeitlich konsistent generieren; Lehrer aktiv und verteilt zuweisen; reale Mix-Verhältnisse zwischen Kunden, Veranstaltungen, Buchungen und Geräten simulieren; defekte und ausgemusterte Geräte mit datierten Zustandsverläufen modellieren. Erst danach lohnt sich die Feinoptimierung nutzungsbezogener Abfragen.

## 5. Index- und Constraint-Inventar aus dem Repository

Die zwei SQL-Migrationen enthalten – **sofern unverändert angewandt** – 16 Primärschlüsselindizes, 19 weitere nicht-eindeutige Indizes, 16 reguläre UNIQUE-Indizes, vier zusätzliche UNIQUE-Indizes und fünf Exclusion-Constraints, die eigene GiST-Indizes erfordern. Zusammen ergibt das **60 indextragende Definitionen**. Die Zahl ist eine **Analyse des Migrationscodes**, keine Abfrage von `pg_indexes` einer laufenden Instanz. Dazu kommen CHECK-Constraints, Fremdschlüssel, verschiedene Trigger und Row Level Security.

### 5.1 Bereits gut abgesicherte Zugriffspfade

| Tabelle / Bereich | Bereits vorhanden | Einschätzung |
|---|---|---|
| `course_sessions` | `(instructor_id, start_at)`, `(course_id)` und GiST-Exclusion für Lehrerintervalle | Gute Grundlage für Kalender- und Integritätsprüfungen. |
| `dive_trips` | `(instructor_id, start_at)`, `(site_id)` und GiST-Exclusion | Nicht ohne Messungen durch neue Einzelindizes ersetzen. |
| `equipment_allocations` | B-Tree `(equipment_id)`, `(start_at,end_at)` und GiST für Geräte-Zeitüberschneidung | GiST wird auch zur Verhinderung unzulässiger Belegungen gebraucht. |
| `equipment` | `(equipment_type, retired_at)` | Für Typ-/Aktivitätsfilter plausibel, aber Verteilungen müssen stimmen. |
| `invoices` | `(customer_id)`, `(paid_at, due_at)`, UNIQUE auf `booking_id`, `rental_id`, `invoice_number` | Bereits geeignet für Kundenrechnungen und typische offene Forderungen. |
| `bookings` | `(session_id)`, `(trip_id)` sowie zwei **partielle** UNIQUE-Indizes mit `customer_id` als führender Spalte | Für Eventteilnehmer gut; allgemeine Historien inklusive Stornos und nach Buchungsdatum sortiert nicht unbedingt optimal. |

### 5.2 Zwei eindeutig doppelte B-Tree-Indizes

Die Initialmigration erzeugt für `invoices.booking_id` sowohl `invoices_booking_id_key` (UNIQUE) als auch `invoices_booking_id_idx` (normaler B-Tree). Entsprechend existieren `invoices_rental_id_key` und `invoices_rental_id_idx` für `rental_id`.

Die nicht-eindeutigen Einzelindizes haben **denselben Schlüssel** wie ihre UNIQUE-Pendants; für reine Gleichheits- und Join-Suchen wird kein zusätzlicher Zugriffspfad benötigt. Sie erhöhen aber Indexspeicher, WAL und Änderungsarbeit. Eine kontrollierte Entfernung der doppelten **nicht-eindeutigen** Indizes ist ein plausibler Kandidat. Vor einer Umsetzung: `pg_indexes`/`pg_stat_user_indexes` kontrollieren, echte Zugriffe beobachten, die Migration als neue Prisma-Migration dokumentieren und Indizes im Zielsystem nicht blind löschen.

Andere scheinbar doppelte Schlüssel – etwa der zusammengesetzte eindeutige Schlüssel `(id,allocation_type)` bei `equipment_allocations` – sind **für bestehende zusammengesetzte Fremdschlüssel erforderlich** und dürfen nicht nur aufgrund redundanter Eindeutigkeit entfernt werden.

## 6. SQL-Workload: konkrete Messhypothesen

Für diesen Stand ist im Repository keine produktive Endnutzer-API mit aufgezeichneten häufigsten SQL-Abfragen enthalten. Die folgenden Queries sind deshalb **fachlich begründete Testfälle**, keine behauptete Produktions-Workload.

| Nr. | Geschäftsvorgang | Hypothese und konkreter Kandidat | Erfolgskriterium |
|---|---|---|---|
| Q1 | Gesamte Buchungshistorie eines Kunden, neueste zuerst | Neuer B-Tree auf `bookings (customer_id, booked_at DESC, id DESC)` könnte Suche und Sortierung verbinden. | Niedrigere p50/p95, gleicher Ergebnis-Hash; Mehrkosten beim INSERT vertretbar. |
| Q2 | Geplante Kurstermine mit bestätigter Belegung | Optional partieller Index `(start_at,id) WHERE status='planned'`. | Nur relevant bei deutlich mehr als derzeit 300–1.800 Kursterminen. |
| Q3 | Freie Ausrüstung nach Typ und Zeitraum | Bestehende Geräte-B-Tree- und GiST-Exclusion-Indizes nutzen; SQL-Prädikate so formulieren, dass die Range-Operatoren erkannt werden. | Kein unnötiger Sortier-/Seq-Scan auf großer Allokationstabelle; keine Integritätsverluste. |
| Q4 | Offene überfällige Rechnungen | Bestehender Index `(paid_at,due_at)` gegen partiellen `(due_at,id) WHERE paid_at IS NULL` vergleichen. | Zusätzlicher Index nur bei messbarem Gewinn und geringer Schreiblast. |
| Q5 | Monatsumsätze aus `invoices` | Bei seltener Ausführung wahrscheinlich korrektes sequenzielles Aggregieren; Materialized View nur bei wiederholten teuren Dashboards. | Reduzierte Gesamtkosten *inklusive* Aktualisierung. |
| Q6 | Lehrer-Kalender | Vorhandener Index `(instructor_id,start_at)` sollte bereits helfen. | Bestätigung des Planers, keine unnötigen neuen Indizes. |
| Q7 | Belegungskonflikt eines Geräts | Bestehenden GiST-Index auf `(equipment_id, tstzrange(...))` prüfen. | Gute selektive Ausführung bei zugleich unveränderten Constraints. |

**Messstrategie:** `ANALYZE`, mindestens 5 Warmups + 30 Wiederholungen, `EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)`, Median und p95, Plan-Knoten, gelesene/getroffene Blöcke, Vergleich auf **derselben Datenbasis** mit identischer Query und identischen Parametern. Nach jeder Indexvariante Ergebnis-Hashes vergleichen. Der mitgelieferte Runner automatisiert diese Schritte für die sieben Queries.

PostgreSQLs Planner kann auf kleinen Tabellen oder bei großem Trefferanteil einen `Seq Scan` absichtlich bevorzugen. Das ist kein Beweis für einen fehlenden Index. `EXPLAIN ANALYZE` misst außerdem die Engine-Ausführung mit Instrumentierungs-Overhead und ist nicht identisch mit der End-to-End-Zeit der Anwendung.

## 7. Warum bestimmte Optimierungen derzeit nicht wirtschaftlich sind

| Maßnahme | Nutzenpotenzial | Kosten / Risiken | Urteil vor Messung |
|---|---|---|---|
| **Datengenerator realitätsnäher skalieren** | Sehr hoch für **Aussagekraft** sämtlicher Performance-Ergebnisse | Mittlerer Implementierungs- und QA-Aufwand; keine DB-Migration | **Priorität 1** |
| **`ANALYZE` nach Import / relevante Statistiken prüfen** | Hoher Nutzen bei schlecht geschätzten Selektivitäten | Geringer Aufwand | **Unbedingt durchführen** |
| **Q1-Index auf Kundenhistorie** | Potenziell gut bei vielen Buchungen/Kunde | Zusätzliche Indexseiten, WAL, Inserts; aktueller Bestand nur 4.401 Buchungen | **Gezielt testen, nicht vorab einbauen** |
| **Doppelte Rechnungsindizes entfernen** | Weniger Speicher und Schreibarbeit ohne bekannten Queryverlust | Migrationspflege und Absicherung tatsächlicher DB-Definitionen | **Prüfenswert, eher geringe Umsetzungskosten** |
| **Zusätzlicher partieller Rechnungsindex** | Bei wenigen offenen Rechnungen evtl. Vorteil | Bestehender Mehrspaltenindex könnte schon gleich gut sein | **Nur bei überzeugenden EXPLAIN-Messungen** |
| **Materialized View für Monatsumsätze** | Wiederholte Reporting-Abfragen können stark profitieren | Aktualisierung, Datenfrische, Zusatzspeicher, Synchronisation | **Erst bei nachweislich teurer Berichterstattung** |
| **Tabellenpartitionierung** | Bei extrem großen Zeitreihen und selektiven Zeitfiltern sinnvoll | Hoher Aufwand mit FKs, Constraints, Prisma, Migrationen und Betriebsprozessen | **Für gegenwärtige Datenmenge nicht begründet** |
| **Breite Denormalisierung / Redesign** | Weniger Joins in bestimmten Queries | Hohe Änderungs- und Konsistenzkosten, Migration aller Komponenten | **Nicht empfehlenswert ohne starke Lastbelege** |
| **GiST/Trigger/Constraints für Import deaktivieren** | Könnte Bulk-Import beschleunigen | Integrität wird gerade in euren Testdaten nicht mehr geprüft | **Nicht als valide Optimierung akzeptieren** |
| **Streaming-Validator neu schreiben** | Weniger RAM bei vielen Millionen CSV-Zeilen | Mittlerer Entwicklungs- und Testaufwand | **Bei 1 Mio. noch kein dringendes Projektziel** |

Ein wirtschaftlicher Vergleich berücksichtigt nicht nur den größten beobachteten Speedup. Beispiel *rein illustrativ*: 5 ms Ersparnis bei 1.000 Ausführungen pro Tag entsprechen lediglich **5 Sekunden** kumulierter Query-Laufzeit täglich. Wenn derselbe Index viele Schreibvorgänge verteuert und zusätzlichen Pflegeaufwand benötigt, ist eine große Migration damit kaum zu rechtfertigen. Unter stark anderer Last kann dieselbe Indexentscheidung sinnvoll sein. Die echten Aufrufzahlen fehlen aktuell und müssen für eine belastbare Wirtschaftlichkeitsaussage geschätzt oder gemessen werden.

## 8. Betriebs- und Sicherheitsbefunde mit Performance-Relevanz

1. **`db/prisma/seed.sql` beginnt mit `TRUNCATE ... RESTART IDENTITY CASCADE` außerhalb des folgenden `BEGIN`.** Das zugehörige `db/scripts/db-test.sh` nutzt die Verbindung aus `DIRECT_URL` und führt das Seed-Skript aus. Diese Funktion darf **niemals unbesehen** gegen die gemeinsame Supabase-Datenbank laufen. Für Performancevergleiche ist eine isolierte, frische Instanz zwingend.
2. Der neuere Generator enthält `backup`, `push` und `reset`. Die Datenbanknamen-Prüfung in `check_db_identity` greift bei destruktiven Operationen nur für `--database test`; `--database prod` ist damit nicht entsprechend geschützt. Die vorhandenen CSV-Backups sind kein vollständiger konsistenter PostgreSQL-Dump.
3. Das übergebene ZIP enthält eine Datei `env/test`, und der Generator lädt sie mit `override=True`. Das kann einen zuvor gesetzten Umgebungswert überschreiben. Diese Datei aus dem Original-ZIP ist **nicht** Teil des bereitgestellten Benchmarkpakets; lokale Tests sollen eine absichtlich neu erzeugte Verbindungsdatei verwenden.
4. Row Level Security ist laut SQL-Migration aktiviert; die Rechte eines Benchmarkrollen-Nutzers können von Supabase-Produktionsrollen abweichen. Indexmessungen mit Superuser dürfen nicht ungeprüft als produktionsgleiche Zugriffslatenz ausgegeben werden.
5. `COPY` ruft beim echten Import Trigger und Constraints auf; dadurch kann die importseitige Datenbankarbeit deutlich größer sein als die lokale CSV-Erzeugungszeit. Integritätsregeln zur künstlichen Beschleunigung zu deaktivieren würde eure Forschungsfrage verändern.

## 9. PostgreSQL-Integration – auszuführen auf einer isolierten Instanz

In `benchmark_pg/` liegen:

- `compose.yaml`: Lokales PostgreSQL 17 auf `127.0.0.1:55432`, Datenbank `tauchdb_bench`.
- `benchmark_postgresql.py`: Parameterisierte Read-Queries Q1–Q7, 5 Warmups + 20/30 Wiederholungen, p50/p95, Plan-JSON, vorübergehende Kandidatenindizes und optional rückgerollte INSERT- sowie Parallelitätsmessungen.
- `README.md`: Verbindlicher Ablauf zum Einspielen **beider Originalmigrationen**, Vorbereiten einer bereinigten Generator-Kopie, Laden und Prüfen des Datensatzes und Ausführen des Benchmarks.

Das Testprogramm blockiert nichtlokale Datenbankhosts und Datenbanknamen ohne `test`, `bench` oder `sandbox`. Indexexperimente werden innerhalb einer Transaktion durchgeführt und **zurückgerollt**. Die korrekte Python-Syntax und der Sicherheitsfilter wurden hier geprüft; die Ausführung gegen PostgreSQL steht ausdrücklich aus.

### Mindest-Testmatrix für den Teamlauf

| Testfamilie | Umfang | Warum erforderlich? | Status in dieser Analyse |
|---|---|---|---|
| Integrität nach Import | `load`, `verify --negative`, alle Originaltrigger | Geprüfte Daten müssen von PostgreSQL akzeptiert werden | **Offen – kein PostgreSQL** |
| Reiner CSV-Generator | Vier Lastprofile, je drei Wiederholungen | Datenerstellung darf nicht dominieren | **Gemessen** |
| Unabhängige CSV-Validierung | Vier Profile, alle 16 Tabellen | Referenzen und Zeiten vor Import prüfen | **Bestanden** |
| Read-Latenz und Query-Pläne | Q1–Q7, Warmup, Median/p95, EXPLAIN BUFFERS | SQL-Optimierung tatsächlich nachweisen | **Runner erstellt, Ausführung offen** |
| Index-Vorher/Nachher | Q1, Q2, Q4; Index-Bytes, Ergebnisidentität | Nettoeffekt statt Vermutung | **Runner erstellt, Ausführung offen** |
| Schreiboperation / Constraintkosten | Buchungs-INSERT mit SAVEPOINT/ROLLBACK | Zusätzliche Indizes verteuern Änderungen | **Runner erstellt, Ausführung offen** |
| Parallelität | 1/4/16 Clients, p95 und Queries/s | Wirkung der Latenz bei Last | **Runner erstellt, Ausführung offen** |
| Echte Importzeit | `COPY` mit aktiven Triggern für verschiedene Profile | CSV-Erzeugung ≠ Datenbankimport | **Offen** |
| Kalt-/Warm-Cache-Vergleich | getrennte reproduzierbare Läufe | Unterschied zwischen I/O und Cache | **Offen** |

### Mess- und Dokumentationsregeln

- Daten je Variante identisch halten: Seed, CSV-Hash, Tabellenzahlen und PostgreSQL-Version festhalten.
- Vor jeder Messreihe **Statistiken aktualisieren**; `ANALYZE` nach Bulk-Import.
- Server-Hardware, Bufferkonfiguration, ggf. Pooling, Netzwerkweg und Messrolle dokumentieren.
- Pläne, Median und p95 gemeinsam berichten; **keinen einzelnen Bestwert** als Ergebnis verkaufen.
- `EXPLAIN ANALYZE` und Anwendungslatenz getrennt ausweisen.
- Zunächst aufgewärmten Cache untersuchen; Kalt-Cache-Experimente auf einer separaten wiederherstellbaren Instanz durchführen.
- Bei Import-/Schreibtests die Integrität nicht ausschalten; die Anzahl tatsächlicher Triggerausführungen und Indexbytes berücksichtigen.
- Danach eine Entscheidung treffen, auch wenn sie lautet: **„Keine zusätzliche Optimierung erforderlich.“**

## 10. Konkrete Arbeitsreihenfolge für das vierköpfige Team

**Arbeitspaket A – Testdaten verbessern (Silas).** Für das Benchmarkprofil nicht nur Gerätezahl, sondern insbesondere Kunden, Sessions, Trips und Buchungen skalieren; Tauchlehrer-Auslastung verteilen; die `created_at`/`booked_at`-Zeitlogik und den Kleinfall-Bug korrigieren. Je Version Seed und Hashes dokumentieren.

**Arbeitspaket B – Datenbankbasis und Import (Manuel).** Eine frische lokale PostgreSQL-Instanz mit den zwei Originalmigrationen vorbereiten. 29k und 157k zuerst importieren; `ANALYZE` ausführen und `verify --negative` protokollieren. Danach gegebenenfalls das 1-Mio.-Profil getrennt testen.

**Arbeitspaket C – Abfragen und Pläne (Niko).** Sieben Workload-Queries prüfen, Query-Parameter auf repräsentative Kunden/Lehrer/Geräte ausrichten; `EXPLAIN`-Pläne und p50/p95 analysieren. Vorhandene Indexwirkung ausdrücklich dokumentieren.

**Arbeitspaket D – Nutzenabwägung und Abgabe (Jakob).** Nutzen und Nebenkosten vergleichen, bestehende redundante Rechnungsindizes prüfen, Empfehlungen in eine nachvollziehbare Entscheidungsmatrix übernehmen; Ergebnisse und Limitationen für die Präsentation verdichten.

### Entscheidung nach Messung

- **Index übernehmen**, wenn der Gewinn bei relevantem Aufrufvolumen robust nachweisbar ist, Ergebnisse identisch bleiben und Insert-/Speicherkosten tragbar sind.
- **Index nicht übernehmen**, wenn PostgreSQL ohnehin einen günstigen Plan verwendet oder der Gewinn in der Größenordnung des Messrauschens liegt.
- **Schema nicht umbauen**, solange die Workload keine dauerhafte systematische Schwachstelle zeigt.
- **Generator zuerst korrigieren**, wenn ein Benchmark die fachlichen Lastverhältnisse nicht realistisch abbildet.

## 11. Schlussbewertung

Der Datenbankentwurf ist für die Lehrveranstaltung bereits deutlich über einem minimalen CRUD-Schema: Integritätsregeln werden bewusst in PostgreSQL selbst abgesichert. **Die derzeit beste Optimierung ist nicht ein neuer Index, sondern ein professioneller Messaufbau mit repräsentativen Daten.**

Für das nächste Portfolio bietet sich eine gut begründbare Geschichte an: Ausgangssystem mit originalen Constraints und Indizes → vier definierte Lastprofile → sieben typische Abfragen → reale EXPLAIN-Pläne → drei gezielte Kandidatenindizes → Entscheidung nach Lesegewinn, Schreibkosten, Speicher und Wartungsaufwand. Es ist fachlich vollkommen legitim, wenn ein vermeintlich schnellerer Ansatz am Ende **nicht übernommen** wird, weil Kosten und Komplexität größer sind als der praktische Vorteil.

---

## Quellen und Artefakte

**Primärquellen:** [TauchDB, Commit 8db0b11](https://github.com/ADT-2026/TauchDB/commit/8db0b11f32f421f0cbf338e3e94dd54f498f4429); `schema.prisma`, beide Migrationen, `README`, `tests.sql`, `seed.sql`, Script `db-test.sh`; Generatorarchiv mit Commitangabe `fcb0a650`; erzeugte CSV-Dateien, Original-Manifest und Offline-Validierung.

**PostgreSQL-Dokumentation:** [Using EXPLAIN](https://www.postgresql.org/docs/current/using-explain.html), [ANALYZE](https://www.postgresql.org/docs/current/sql-analyze.html), [Indexes](https://www.postgresql.org/docs/current/indexes.html), [Partial Indexes](https://www.postgresql.org/docs/current/indexes-partial.html), [CREATE INDEX](https://www.postgresql.org/docs/current/sql-createindex.html), [Monitoring](https://www.postgresql.org/docs/current/monitoring-stats.html).

**Reproduzierbare lokale Ergebnisse:** `generation_repeat_results.json`, `dataset_audit.json`, `reproducibility.json`; vier Testdatensätze und Prüfprotokolle lokal erzeugt. Die Messdaten und das PostgreSQL-Benchmarkpaket sind zusätzlich zu diesem Bericht bereitgestellt. Sensible lokale Verbindungsdateien aus dem hochgeladenen Archiv sind **nicht** enthalten.
