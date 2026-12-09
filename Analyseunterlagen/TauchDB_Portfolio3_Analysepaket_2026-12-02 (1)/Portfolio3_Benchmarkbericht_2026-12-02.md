# TauchDB / DiveManager — PostgreSQL-Performanceanalyse

**Portfolio 3 · Erweiterter Massendaten- und Optimierungsbenchmark**  
**Stand: 02.12.2026 · PostgreSQL 17.12 · Supabase Free · Frankfurt (eu-central-1)**

> **Kurzfazit:** Die TauchDB-Testinstanz enthält jetzt **263.778 Datensätze in 16 Tabellen**, darunter **100.105 Buchungen** und **95.111 Rechnungen**. Die beste gemessene Verbesserung ist eine reine SQL-Umschreibung: **63,414 → 3,7895 ms** im Median für die Liste der nächsten 50 Kurstermine (**16,73× schneller**, identische Ergebnismenge). Ein zusätzlicher Kundenhistorienindex ist unter bestimmten Abfragemustern sehr effektiv, aber **nicht pauschal wirtschaftlich**, weil vorhandene partielle Indizes aktive Buchungen schon schnell bedienen. Die Python-CSV-Erzeugung wurde unabhängig davon mit **240.603 Datensätzen**, **686.870 Offline-Checks** und reproduzierbaren Ergebnissen geprüft.

## 1. Testumgebung und Datenherkunft

| Merkmal | Tatsächlich überprüfter Zustand |
|---|---|
| Datenbank | PostgreSQL 17.12.0.002, Supabase Free, Region `eu-central-1` |
| Isoliertes Testprojekt | `dmnfppjwgwxyiyjaxpqv` — [Dashboard](https://supabase.com/dashboard/project/dmnfppjwgwxyiyjaxpqv) |
| Projekt-Repository | [ADT-2026/TauchDB](https://github.com/ADT-2026/TauchDB), Main-Commit `8db0b11f32f421f0cbf338e3e94dd54f498f4429` |
| Originalmigrationen | `20261109154332_init` und `20261109154333_constraints` erfolgreich eingespielt |
| Python-Generator | `tauchdb_generator_v3.py`, Branch `weitere_datenbankfunktionen`, Commit `fcb0a6500b37b0121850253b050480e5b8e281cd` |
| Live-PostgreSQL-Testdaten | KI-Beispielseed (578 Zeilen) plus gezielt per **SQL `generate_series`** erzeugte Lastdaten |
| Python-Testdaten | **Separat**, nicht auf PostgreSQL importiert; CSV-Dateien lokal erzeugt/validiert |
| Datenbankgröße nach Abschluss | **64.321.203 Bytes ≈ 61,34 MiB** |
| Free-Limit | **500 MB Datenbankgröße pro Projekt** nach Supabase-Preisübersicht; Projekt weiterhin Free und aktiv |
| Kostenstatus | Keine kostenpflichtige Projektvariante, kein Upgrade oder Add-on angelegt; Organisation weiterhin im Free-Plan |

**Transparenz zur Herkunft:** Die Live-Massendaten entstammen nicht den Python-CSV-Dateien. Der Connector ermöglicht SQL-Abfragen, aber in dieser Umgebung keinen direkten lokalen `psycopg COPY`-Import. Ein identischer Vergleich von CSV-Importleistung und SQL-Insertleistung wurde daher **nicht** durchgeführt.

### 1.1 Finale Live-Datengröße

| Tabelle | Zeilen | Tabelle | Zeilen |
|---|---:|---|---:|
| `bookings` | 100.105 | `invoices` | 95.111 |
| `equipment_allocations` | 24.089 | `equipment_rentals` | 16.015 |
| `customers` | 10.028 | `equipment` | 8.036 |
| `equipment_maintenance` | 8.007 | `course_sessions` | 2.017 |
| `instructors` | 205 | `equipment_assignments` | 67 |
| `customer_certifications` | 46 | `instructor_certifications` | 15 |
| `dive_trips` | 12 | `certifications` | 10 |
| `dive_sites` | 8 | `courses` | 7 |
| **Summe** | **263.778** | **Tabellen** | **16** |

Der Live-Bestand wurde von anfangs ungefähr 10.105 auf **100.105 Buchungen** erweitert, um Buchungsabfragen messbar zu belasten. Es wurden **1.000 weitere Kurstermine**, **80.000 Rechnungen** (plus später 5.000 gemessene INSERTs), **8.000 Geräte** und **24.000 Ausrüstungsbelegungen** hinzugefügt. Nach allen Tests blieb die Datenbank mit rund **61 MB** deutlich unter dem Free-Kontingent.

**Modellgrenze:** Die 2.000 eigens für Lasttests erzeugten Kurstermine haben jeweils genau **50 bestätigte Buchungen** bei Kapazität 100; die 10.000 zusätzlichen Kunden haben jeweils 10 Kursbuchungen. Diese bewusst gleichmäßige Verteilung ist kontrollierbar, aber **keine empirisch repräsentative Tauchschul-Nachfrage**. Die zusätzlichen Kurstermine nutzen einen Basiskurs ohne Zertifikatsvoraussetzung. Für die spätere Produktivitätsbewertung wären auch schiefe Auslastung, Stornierungen, beliebte Kunden und zertifizierungspflichtige Kurse erforderlich.

## 2. Messmethodik

Die SQL-Leseabfragen wurden mit `EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)` auf **demselben Datenstand** ausgeführt. Erfasst ist ausschließlich `Execution Time` in Millisekunden; **Planning Time, Verbindungsaufbau und Netzwerklatenz sind nicht enthalten**. Die Query-Paare wurden abwechselnd ausgeführt, jeweils **6 Mal pro Variante**. Nach Massendatengenerierung wurden die betroffenen Tabellen mit `ANALYZE` aktualisiert.

Bei Indexänderungen gab es einen **A/B/A-Test**: zuerst ohne Index, dann mit experimentellem Index und schließlich erneut ohne Index. Der Testindex wurde zum Schluss entfernt; **keine experimentellen Indizes bleiben übrig**. Die Supabase-Migrationshistorie des isolierten Projekts enthält die Testindex-Operationen, das GitHub-Repository wurde nicht verändert.

Dies sind **warm-cache-orientierte Einzelabfragebenchmarks auf Free-Nano-Hardware**, kein stabiler Produktions-Benchmark mit dedizierter CPU, echten parallelen Endbenutzern oder Kaltstarttests. Einige Ausreißer verdeutlichen den Einfluss gemeinsam genutzter Hardware.

## 3. Ergebnisse im Überblick

| Test | Ausgang | Alternative | Median-Ausführung | Effekt |
|---|---|---|---|---|
| Liste nächster 50 Kurstermine | JOIN + COUNT vor LIMIT | 50 Termine vor JOIN auswählen | **63,414 → 3,7895 ms** | **16,73× schneller** |
| Kundenhistorie, alle Status | Seq Scan nach erneutem Indexabbau | `(customer_id, booked_at DESC, id DESC)` | **7,706 → 0,154 ms** | **50,04× schneller** |
| Aktive Kundenbuchungen | vorhandener partieller Index | kein neuer Index nötig | **0,177 ms** | schon schnell |
| Verfügbare Regulatoren, belegtes Zeitfenster | `tstzrange` / GiST | skalare Intervallprädikate | **6,9215 → 4,5085 ms** | **1,54× schneller** |
| Monatsumsatz, vollständige Rechnungstabelle | bestehender Plan | keine Optimierung durchgeführt | **47,366 ms** | Seq Scan angemessen |
| 1.000 neue Rechnungen mit Triggern | 5 reale INSERT-Batches | keine Vergleichsoptimierung | **161,629 ms / 1.000 Zeilen** | Schreibreferenz, **kein** Speedup-Nachweis |

![Gemessene Ausführungszeiten ausgewählter Leseabfragen](plots/vergleich_leseabfragen.png)

### 3.1 Kurstermine: Query-Rewrite ohne zusätzliche Indizes

**Ausgangsabfrage:**

```sql
SELECT s.id, s.start_at, s.max_participants, count(b.id) AS occupied
FROM public.course_sessions s
LEFT JOIN public.bookings b
  ON b.session_id=s.id AND b.booking_status='confirmed'
WHERE s.status='planned'
  AND s.start_at BETWEEN '2027-01-01' AND '2027-06-01'
GROUP BY s.id
ORDER BY s.start_at, s.id
LIMIT 50;
```

**Optimiert:**

```sql
WITH selected AS MATERIALIZED (
  SELECT id, start_at, max_participants
  FROM public.course_sessions
  WHERE status='planned'
    AND start_at BETWEEN '2027-01-01' AND '2027-06-01'
  ORDER BY start_at, id
  LIMIT 50
)
SELECT s.id, s.start_at, s.max_participants, count(b.id) AS occupied
FROM selected s
LEFT JOIN public.bookings b
  ON b.session_id=s.id AND b.booking_status='confirmed'
GROUP BY s.id, s.start_at, s.max_participants
ORDER BY s.start_at, s.id;
```

- **Originalmessungen:** 71,831 / 63,312 / 62,358 / 63,172 / 65,697 / 63,516 ms; Median **63,414 ms**.
- **Optimierte Messungen:** 4,063 / 3,761 / 3,800 / 3,779 / 3,907 / 3,744 ms; Median **3,7895 ms**.
- **Ergebnisvalidierung:** beide Abfragen liefern **50 Zeilen**, bidirektionales `EXCEPT`: **0 Unterschiede**.
- **Planursache:** Ursprünglich werden Buchungen zu vielen Terminen gruppiert, bevor `LIMIT 50` wirkt. Optimiert werden zuerst 50 Termine bestimmt und anschließend deren Buchungen über vorhandene Terminindizes gezählt.
- **Grenze:** Äquivalenz gilt nur, wenn die Auswahl der 50 Termine **nicht** von einem Buchungsaggregat abhängt; bei `HAVING`, „nur freie Plätze“ oder anderen aggregatabhängigen Filtern muss die Umschreibung gesondert bewiesen werden.

**Wirtschaftliche Empfehlung: Priorität 1.** Eine SQL-Änderung ohne Schemaumbau oder zusätzliche Indexpflege spart auf dem untersuchten Datenstand etwa **59,625 ms pro Aufruf**. Sie ist insbesondere bei oft geöffneten Kursübersichten sinnvoll.

### 3.2 Kundenhistorie: Starker Indexeffekt, aber nur bei passender Abfrage

Testindex:

```sql
CREATE INDEX idx_bench_history_large
  ON public.bookings (customer_id, booked_at DESC, id DESC);
```

| Phase | Testläufe | Median | Ausführungsplan |
|---|---:|---:|---|
| A – ohne Index, zuerst | 6 | **20,993 ms** | `Seq Scan` + `Sort` |
| B – mit Index | 6 | **0,154 ms** | `Index Scan` |
| A2 – Index wieder entfernt | 6 | **7,706 ms** | `Seq Scan` + `Sort` |
| Bereits vorhandener Index für nur bestätigte Buchungen | 3 | **0,177 ms** | `bookings_active_trip_key` + `Sort` |

**Wichtig:** Die erste Baseline enthält einen starken Ausreißer von **193,294 ms**. Deshalb wird der wirtschaftliche Vergleich **konservativ zur erneut gemessenen A2-Baseline** angegeben: **7,706 / 0,154 = 50,04×**. Unterschiedliche Baseline-Laufzeiten zeigen, warum aus einer Einzelmessung kein allgemeingültiger Faktor abgeleitet werden darf.

Der getestete Index belegt **4.087.808 Bytes (etwa 3,90 MiB)**. Für den Abruf **aller Status einschließlich Stornierungen** ist er bei 100.000 Buchungen wirksam. Für das übliche Szenario „nur bestätigte Buchungen“ greift dagegen bereits ein **existierender partieller Index** mit **0,177 ms** Median ohne neuen Index.

![A/B/A-Messungen der Kundenhistorie](plots/history_aba.png)

**Wirtschaftliche Empfehlung: bedingt.** Neue Indizes erhöhen Speicherbedarf und müssen bei INSERT/UPDATE/DELETE gepflegt werden; diese Schreibmehrkosten wurden **nicht isoliert quantifiziert**. Wenn die UI überwiegend aktive Buchungen abfragt, ist die zusätzliche Indexmigration angesichts des schon schnellen Bestands voraussichtlich unnötig. Bei häufigen Historienabfragen über alle Status lohnt eine gezielte Lastmessung.

### 3.3 Ausrüstungsverfügbarkeit: SQL-Prädikat statt zusätzlicher Struktur

Die zwei verglichenen Prädikate auf aktiven Belegungen entsprechen sich für gültige halb offene Intervalle:

```sql
-- Variante A: vorhandener GiST-/Exclusion-Constraint verwendbar
AND tstzrange(a.start_at, a.end_at, '[)') &&
    tstzrange('2027-01-07 10:00+01'::timestamptz,
              '2027-01-07 11:00+01'::timestamptz, '[)')

-- Variante B: einfache zeitliche Grenzen
AND a.start_at < '2027-01-07 11:00+01'::timestamptz
AND a.end_at > '2027-01-07 10:00+01'::timestamptz
```

- **GiST/Range:** 6,954 / 6,798 / 6,889 / 6,848 / 6,955 / 7,531 ms; Median **6,9215 ms**.
- **Skalare Prädikate:** 4,531 / 4,809 / 4,480 / 4,419 / 4,559 / 4,486 ms; Median **4,5085 ms**.
- **Äquivalenzcheck:** Beide lieferten **0 freie Regulatoren** im absichtlich vollständig belegten Zeitfenster.
- **Planursache:** Der Range-Weg verwendet den vorhandenen GiST-Index; die skalare Variante verwendet in dieser Konfiguration den B-Tree-Zeitindex. Letztere benötigt **180 statt 345 Shared-Buffer-Hits**.

**Wirtschaftliche Empfehlung: testen und bei relevanten Anfragen ggf. Query anpassen.** Beide Formen sind nur bei korrekt definierten gültigen Intervallen semantisch gleichwertig. Der **GiST-Exclusion-Constraint muss bleiben**, weil er die wichtige fachliche Nichtüberlappungsregel durchsetzt. Das bessere Messergebnis für die skalare Form legitimiert **keine** Entfernung des Constraints.

### 3.4 Umsatzreport: Zusätzlicher Index bringt wenig

```sql
SELECT date_trunc('month', issued_at::timestamp) AS month_bucket,
       sum(total_amount) AS gross_total, count(*) AS invoices_count
FROM public.invoices
GROUP BY 1
ORDER BY 1;
```

**Messungen:** 250,373 / 48,199 / 47,366 / 46,739 / 46,824 ms; Median **47,366 ms**. PostgreSQL wählte `Seq Scan` + Aggregate + Sort. Die erste Messung ist ein deutlicher Ausreißer. Zum Zeitpunkt dieser Messung enthielt `invoices` **90.111 Zeilen**, später wurden nochmals 5.000 Rechnungen für die Schreibmessung ergänzt.

**Wirtschaftliche Empfehlung: keine neue Indexmigration allein wegen dieses Reports.** Die Abfrage benötigt ohnehin nahezu alle Rechnungszeilen. Erst bei sehr häufigem Reporting oder deutlich größerem Bestand wäre eine materialisierte Aggregation mit Refresh-Konzept zu prüfen. Dieses Konzept erhöht Implementierungsaufwand und birgt Staleness-/Konsistenzfragen.

### 3.5 Schreiblast: Fünf echte INSERT-Batches mit aktiven Triggern

Für **fünf Durchläufe zu je 1.000 neuen Rechnungen** wurde `EXPLAIN ANALYZE` um ein `INSERT ... SELECT` ausgeführt. Die Testdaten wurden **tatsächlich geschrieben**; Rechnungen stiegen von **90.111 auf 95.111**. Jeder Batch durchlief Fremdschlüssel- und Rechnungskunden-Trigger.

| Batch | Zeilen | Gesamtzeit | Summe ausgewiesener Triggerzeiten |
|---|---:|---:|---:|
| 1 | 1.000 | 320,151 ms | 68,429 ms |
| 2 | 1.000 | 176,217 ms | 62,818 ms |
| 3 | 1.000 | 161,629 ms | 60,262 ms |
| 4 | 1.000 | 153,779 ms | 58,100 ms |
| 5 | 1.000 | 151,452 ms | 57,302 ms |
| **Median** | **1.000** | **161,629 ms** | **60,262 ms** |

Die angegebenen Triggerzeiten entsprechen den im Ausführungsplan ausgewiesenen Foreign-Key- und Kundenabgleich-Triggern. Ein Triggeranteil von rund **37 %** am medianen Batch ist erkennbar, aber **kein separater Vergleich mit deaktivierten Triggern**. Eine Deaktivierung dieser Constraints wird ausdrücklich **nicht empfohlen**, weil sie Datenintegrität gefährden würde.

Dies ist ein **INSERT-SELECT-End-to-End-Batch**, der auch die Suche nach noch nicht abgerechneten Buchungen umfasst; er ist **kein reiner COPY-Importbenchmark und keine TPS-Messung mit mehreren Clients**.

## 4. Integritäts- und Konsistenzprüfung

Nach der Datenerweiterung wurden SQL-Abfragen auf Verletzungen der fachlichen Regeln ausgeführt. Folgende gezählte Verletzungen wurden jeweils **mit 0** bestätigt:

| Regel | Verstöße |
|---|---:|
| Überbuchte Kurstermine | 0 |
| Doppelte aktive Kursbuchungen pro Kunde | 0 |
| Rechnungskunde stimmt nicht mit Buchungskunde überein | 0 |
| Rechnungsbetrag weicht beim neuen Benchmark-Seed vom Kurspreis ab | 0 |
| Ausrüstungsbelegungen ohne passenden Detaildatensatz | 0 |
| Zeitlich überlappende nicht stornierte Ausrüstungsbelegungen | 0 |
| Buchungen ohne genau ein Ziel (Kurs oder Ausflug) | 0 |
| Ungültige Kurszertifizierung für bestätigte Buchung | 0 |
| Buchung nach Beginn der Veranstaltung | 0 |
| Tauchlehrer gleichzeitig für Kurs und Ausflug | 0 |
| Ungültige Rechnungsdatums-Reihenfolge | 0 |

Die bestehenden `UNIQUE`-, `CHECK`-, Foreign-Key- und Exclusion-Constraints waren bei der Massendatenerzeugung aktiv. **0 Verstöße bei diesen Abfragen bedeutet nicht**, dass alle denkbaren Datenqualitätsregeln oder alle neun automatischen SQL-Negativtests erneut unter diesem Lastbestand ausgeführt wurden.

## 5. Python-Generator v3 – unabhängiger Skalierungstest

Der aus dem zuvor bereitgestellten ZIP rekonstruierte Originalgenerator wurde **zweimal** mit exakt gleichen Parametern ausgeführt:

```bash
python tauchdb_generator_v3.py --mode generate \
  --out ./csv_240k --customers 10000 --instructors 200 \
  --sessions 1800 --trips 400 --equipment 16000 \
  --years 4 --start-year 2025 --as-of-date 2026-11-22 \
  --seed 123 --quiet
python inspect_dataset.py --out ./csv_240k
```

| Kennzahl | Ergebnis |
|---|---:|
| Generierte Tabellen | 16 |
| Datensätze gesamt | **240.603** |
| Buchungen | 24.721 |
| Ausrüstungsbelegungen | 60.819 |
| Rechnungen | 54.580 |
| Generierung Lauf 1 / 2 | **2,814 / 2,750 Sekunden** |
| Offline-Prüfoperationen | **686.870** |
| Gemeldete Fehler | **0** |
| SHA-256-Vergleich | **16 von 16 CSV-Dateien byteidentisch** |

Die CSV-Ausgabe ist synthetisch und reproduzierbar. Die Offline-Prüfung deckt nur die implementierten Regeln ab, ersetzt keine PostgreSQL-Constraint- oder Triggerprüfung nach einem tatsächlichen Import. Die Ausgangsdaten des Python-Generators sind **nicht** mit dem SQL-Livebestand gleichzusetzen. Die CSVs und Prüfnachweise liegen im Archiv.

## 6. Indexinventar und Einsparpotenzial

Im ursprünglichen Prisma-Modell existieren für `invoices.booking_id` und `invoices.rental_id` jeweils ein **UNIQUE-B-Tree-Index und ein zusätzlicher normaler B-Tree-Index** mit identischem Schlüssel. Die separat angelegten normalen Indizes hatten im Livebestand:

| Index | Speicher |
|---|---:|
| `invoices_booking_id_idx` | 2.039.808 Bytes |
| `invoices_rental_id_idx` | 606.208 Bytes |
| **Summe** | **2.646.016 Bytes ≈ 2,52 MiB** |

Die Unique-Indizes können die exakte Schlüsselsuche bereits bedienen. Ein Entfernen der doppelten normalen Indizes ist **ein plausibler struktureller Cleanup**, dessen tatsächlicher Schreiblaufzeitgewinn jedoch nicht separat gemessen wurde. Wegen Migration, Prisma-Schemaanpassung und Regressionstests sollte dies bei einem ohnehin anstehenden Schema-Release erfolgen statt als dringende Einzelmaßnahme. Die redundant erscheinenden Indizes wurden **nicht gelöscht**.

## 7. Wirtschaftliche Entscheidungsmatrix

| Option | Nachgewiesener Nutzen | Aufwand / Risiken | Urteil |
|---|---|---|---|
| **LIMIT vor Join/Aggregation** | **16,73×**, ca. 59,6 ms pro Abfrage gespart | Kleine Query-Änderung; Gleichheit bei Aggregatfiltern neu beweisen | **Jetzt implementieren, wo semantisch passend** |
| **Index Kundenhistorie aller Status** | **50×** gegenüber konservativer erneuter Baseline | ~4 MB Index, zusätzliche Schreiblast, Nutzen hängt von UI-Abfrage ab | **Nur bei oft genutzter Vollhistorie** |
| Bestehender partieller Buchungsindex | **0,177 ms** bei aktiven Buchungen | Bereits vorhanden; kein Zusatzspeicher | **Beibehalten, kein neuer Index nötig** |
| Skalares Ausrüstungs-Zeitprädikat | **1,54×**, ca. 2,4 ms gespart | Sehr kleiner SQL-Eingriff; Intervallsemantik prüfen | **Gezielt einsetzen, keine Constraint-Änderung** |
| Doppelte Rechnungsindizes reduzieren | Ca. **2,52 MiB** beobachtetes Potenzial | Migration/Tests; Write-Vorteil nicht gemessen | **Gelegentlicher Cleanup, keine Priorität 1** |
| Materialized View Monatsumsatz | Keine Beschleunigung getestet; aktuelle Query ~47 ms | Refresh, veraltete Reports, zusätzliche Infrastruktur | **Aktuell unwirtschaftlich** |
| Partitionierung von Buchungen/Rechnungen | Bei aktuellem Volumen kein Nutzen nachgewiesen | Aufwendige Schlüssel/Constraints/Migrationen/Partitionverwaltung | **Nicht sinnvoll für ~100k Buchungen** |
| Mehr GiST-/B-Tree-Indizes | Bedarf bei vorhandenen Indizes nicht belegt | Write-Overhead, Speicher, Wartung | **Keine pauschale Indexvermehrung** |
| Denormalisierung | Kein Engpass belegt, der sie erfordert | Hohe Konsistenz- und Änderungskosten | **Nicht empfehlenswert** |

## 8. Grenzen und offene Arbeit

- **Keine direkte CSV→PostgreSQL-Importzeit:** Die 240.603 Python-Zeilen wurden lokal erzeugt und geprüft, nicht mit `COPY` importiert. Die SQL-Live-Daten wurden unabhängig erzeugt.
- **Keine echten Multi-Client-Lasttests:** Keine verlässlichen P95-/P99-Latenzen unter simultanen Nutzern, keine Messung von Sperrwartezeiten, Deadlocks oder TPS.
- **Keine Kaltcache-Kontrolle:** `Shared Read Blocks` waren in den betrachteten warmen Leseabfragen überwiegend 0. Auf anderer Hardware können Laufzeitverhältnisse anders aussehen.
- **Freie, geteilte CPU:** Die Kundenhistorie zeigte vor der Indexanlage einen 193-ms-Ausreißer. Daher A/B/A und konservative Interpretation.
- **Synthetische Gleichverteilung:** Terminbuchungen und Rechnungsdaten bilden weder reale saisonale Nachfrage noch Zahlungsausfälle oder unterschiedlich populäre Tauchkurse realistisch ab.
- **Kein Nachweis geringer Schreibkosten zusätzlicher Indizes:** Der Indexvorteil wurde gemessen; zusätzlicher INSERT-/UPDATE-Overhead dagegen nicht isoliert.
- **SQL-Korrektheit:** Query-Umschreibungen sind vor dem produktiven Einsatz mit zusätzlichen WHERE-/HAVING-Filtern auf Ergebnisäquivalenz und Einzelfallgrenzen zu testen.

## 9. Fazit und nächster sinnvoller Arbeitsschritt

**Für Portfolio 3 ist die wichtigste nachgewiesene Maßnahme die Kurstermin-Query-Umschreibung.** Sie reduziert die Arbeit der Datenbank erheblich, ohne neue Indizes oder eine Schemaänderung. Der Historienindex ist technisch stark, aber die wirtschaftliche Entscheidung hängt von der tatsächlichen Benutzeroberfläche ab; wenn die Anwendung meist nur aktive Buchungen zeigt, sind die vorhandenen partiellen Indizes bereits ausreichend. Die bestehende GiST-Absicherung der Ausrüstungsbelegung bleibt fachlich notwendig.

Für einen Abschluss mit Produktionsbezug empfiehlt sich als nächster Schritt ein **externer Lastgenerator mit mehreren PostgreSQL-Verbindungen** (z. B. `pgbench` gegen einen isolierten Datenbankklon) und ein **direkter psycopg-COPY-Import** des Python-Datensatzes. Diese beiden Punkte sind in diesem Bericht explizit **nicht** als erledigt ausgewiesen.

**Kostenkontrolle:** Der Organisationstarif wurde erneut als `free` bestätigt. Die isolierte Testdatenbank ist mit ~61 MB deutlich unter 500 MB; keine kostenpflichtige Ressource wurde angelegt. GitHub und andere bestehende Supabase-Projekte wurden nicht geändert. Die synthetische Testdatenbank bleibt aktiv, um Folgeexperimente zu ermöglichen.

### Quellen

- [GitHub: TauchDB Repository](https://github.com/ADT-2026/TauchDB)
- [PostgreSQL 17: EXPLAIN ANALYZE](https://www.postgresql.org/docs/17/using-explain.html)
- [PostgreSQL 17: Indexes](https://www.postgresql.org/docs/17/indexes.html)
- [Supabase: Pricing](https://supabase.com/pricing)
- [Supabase: Compute & Disk](https://supabase.com/docs/guides/platform/compute-and-disk)
- [Supabase: Testprojekt-Dashboard](https://supabase.com/dashboard/project/dmnfppjwgwxyiyjaxpqv)

*Alle Messreihen und CSV-SHA-256-Prüfsummen befinden sich im zugehörigen Analysepaket. Zeitwerte sind reale PostgreSQL-Ausführungszeiten aus dem isolierten Testprojekt und keine simulierten Benchmarks.*
