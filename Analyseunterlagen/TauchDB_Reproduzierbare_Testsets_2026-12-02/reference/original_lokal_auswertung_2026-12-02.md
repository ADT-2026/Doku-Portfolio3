# TauchDB: Ergebnisse der lokalen SQL-Tests

**Ausgeführt am 02.12.2026 mit der Supabase-CLI des Repositories, PostgreSQL 17.11.**

Alle vier Profile sind erfolgreich importiert und geprüft. 64 Tabellenzahlen stimmen mit den Manifesten überein; 48 Integritätsprüfungen liefern null Verstöße; 36 Negativtests liefern den erwarteten SQLSTATE. Die drei Indexkandidaten wurden jeweils zurückgerollt. Alle 36 Vorher-/Nachher-Vergleiche liefern identische Ergebnis-Hashes.

## Import und Integrität

| Profil | Zeilen | Import + COMMIT + ANALYZE [s] | Tabellenzahlen | Integritätschecks | Negativtests |
|---|---:|---:|---|---|---|
| standard_29k | 29.462 | 0.403 | 16/16 | 12/12 | 9/9 |
| geraete_100k | 100.001 | 1.241 | 16/16 | 12/12 | 9/9 |
| betrieb_157k | 156.778 | 2.135 | 16/16 | 12/12 | 9/9 |
| geraete_1m | 1.000.004 | 12.015 | 16/16 | 12/12 | 9/9 |

Importzeiten sind Client-Wandzeiten einschließlich STDIN-Übertragung und ANALYZE. Alle Originaltrigger und Constraints waren aktiv.

## Sieben Abfragen: tatsächliche PostgreSQL-Zeiten

Werte sind der Median der drei Reihenmediane in Millisekunden. Pro Reihe: fünf Warmups und 30 Messungen mit EXPLAIN ANALYZE. Die Zahlen enthalten die EXPLAIN-Instrumentierung, keine Client- oder Anwendungslatenz.

| Abfrage | Standard 29k [ms] | Geräte 100k [ms] | Betrieb 157k [ms] | Geräte 1 Mio. [ms] |
|---|---:|---:|---:|---:|
| Q1 Kundenhistorie | 0.0925 | 0.0940 | 0.5690 | 0.0770 |
| Q2 Kursbelegung | 0.4050 | 0.4100 | 2.4385 | 0.4125 |
| Q3 Freie Geräte | 0.1480 | 0.9090 | 1.1630 | 0.9145 |
| Q4 Offene Rechnungen | 0.2750 | 0.6205 | 0.6815 | 5.8020 |
| Q5 Fakturierte Monatsbeträge | 0.8795 | 3.4125 | 5.2215 | 20.0010 |
| Q6 Lehrerkalender | 0.0415 | 0.0410 | 0.0320 | 0.0400 |
| Q7 Geräteüberschneidung | 0.0060 | 0.0070 | 0.0070 | 0.0080 |

p95, Zeilenanzahlen und beispielhafte Scans stehen in `lesezeiten.csv`. Einzelwerte, Plan-JSON und Buffers stehen in den jeweiligen `messungen.json` und `lauf_*/Q*_vorher.log`.

Q7 liefert im festen Novemberfenster in allen Profilen null Zeilen. Der zusätzliche positive Test `Q07_mit_treffer.sql` liefert je eine Belegung und nutzt in allen vier Profilen `equipment_allocations_no_overlap` als GiST-Index. Seine Mediane liegen zwischen 0,007 und 0,009 ms.

Q5 summiert fakturierte Beträge im festen Zeitraum 2025 bis vor 2029; Zahlungseingänge werden damit nicht gemessen.

## Indexvergleich

| Profil | Kandidat | Vorher [ms] | Nachher [ms] | Faktor aus den Tabellenmedianen | Index [KiB] |
|---|---|---:|---:|---:|---:|
| standard_29k | Q1 Kundenhistorie | 0.0925 | 0.0080 | 11.56x | 192 |
| standard_29k | Q2 Kursbelegung | 0.4050 | 0.4030 | 1.00x | 16 |
| standard_29k | Q4 Offene Rechnungen | 0.2750 | 0.0250 | 11.00x | 72 |
| geraete_100k | Q1 Kundenhistorie | 0.0940 | 0.0075 | 12.53x | 192 |
| geraete_100k | Q2 Kursbelegung | 0.4100 | 0.4080 | 1.00x | 16 |
| geraete_100k | Q4 Offene Rechnungen | 0.6205 | 0.0285 | 21.77x | 160 |
| betrieb_157k | Q1 Kundenhistorie | 0.5690 | 0.0100 | 56.90x | 1112 |
| betrieb_157k | Q2 Kursbelegung | 2.4385 | 2.3320 | 1.05x | 56 |
| betrieb_157k | Q4 Offene Rechnungen | 0.6815 | 0.0280 | 24.34x | 368 |
| geraete_1m | Q1 Kundenhistorie | 0.0770 | 0.0075 | 10.27x | 192 |
| geraete_1m | Q2 Kursbelegung | 0.4125 | 0.3940 | 1.05x | 16 |
| geraete_1m | Q4 Offene Rechnungen | 5.8020 | 0.0310 | 187.16x | 1224 |

Der Kundenhistorienindex senkt die Zeit deutlich, bei absoluten Einsparungen unter einer Millisekunde. Der partielle Index für offene Rechnungen spart im Million-Zeilen-Profil rund 5,77 ms pro Ausführung. Der zusätzliche Kursindex verändert die Laufzeit nur wenig. Bei diesem Datenmix sind Q1 und Q4 begründete Kandidaten; ein dauerhafter Einbau benötigt noch repräsentative Aufrufzahlen und eine Abwägung der Schreibkosten.

Die zwei im Paket beschriebenen doppelten Rechnungsindizes sind tatsächlich vorhanden: `invoices_booking_id_idx` neben `invoices_booking_id_key` und `invoices_rental_id_idx` neben `invoices_rental_id_key`. Ihre Definitionen und Größen stehen unter jedem Profil in `indizes.csv`. Sie wurden nicht entfernt.

## Erfolgreicher Buchungs-INSERT mit ROLLBACK

| Profil | Ohne Historienindex [ms] | Mit Historienindex [ms] |
|---|---:|---:|
| standard_29k | 0.0560 | 0.0580 |
| geraete_100k | 0.0560 | 0.0565 |
| betrieb_157k | 0.0520 | 0.0535 |
| geraete_1m | 0.0515 | 0.0550 |

Die Unterschiede sind sehr klein. Diese Probe enthält unmittelbare Triggerkosten, aber keinen Commit und keinen dauerhaften Schreibdurchsatz. Ein vollständiger Netto-Kostenvorteil eines Index ist damit noch nicht nachgewiesen.

## Parallele SQL-Abfragen

Q1 mit dem ursprünglichen Indexbestand, je drei kurze pgbench-Reihen. Angegeben ist der Median der drei Ergebnisse.

| Profil | Clients | Abfragen je Reihe | Queries/s | Mittlere Latenz [ms] |
|---|---:|---:|---:|---:|
| standard_29k | 1 | 30 | 6367 | 0.157 |
| standard_29k | 4 | 120 | 19389 | 0.206 |
| standard_29k | 16 | 480 | 32509 | 0.492 |
| geraete_100k | 1 | 30 | 6216 | 0.161 |
| geraete_100k | 4 | 120 | 20583 | 0.194 |
| geraete_100k | 16 | 480 | 33085 | 0.484 |
| betrieb_157k | 1 | 30 | 1620 | 0.617 |
| betrieb_157k | 4 | 120 | 5133 | 0.779 |
| betrieb_157k | 16 | 480 | 8303 | 1.927 |
| geraete_1m | 1 | 30 | 6854 | 0.146 |
| geraete_1m | 4 | 120 | 23342 | 0.171 |
| geraete_1m | 16 | 480 | 34983 | 0.457 |

Das sind lokale Microbenchmarks mit festem Kundenparameter und warmem Cache. Sie messen keinen nachhaltigen API-Durchsatz; parallele p95-Werte wurden nicht erhoben.

## Datenqualität und Repräsentativität

| Profil | Genutzte / vorhandene Lehrer | Buchungen vor Kundenerstellung | Ausgemusterte Geräte | Geplante Termine vor Snapshot |
|---|---:|---:|---:|---:|
| standard_29k | 4 / 80 | 4361 | 0 | 1 |
| geraete_100k | 4 / 80 | 4361 | 0 | 1 |
| betrieb_157k | 11 / 180 | 27333 | 0 | 0 |
| geraete_1m | 4 / 80 | 4361 | 0 | 1 |

Diese Befunde sind von den bestandenen Constrainttests zu unterscheiden. `customers.created_at` wird beim Import vorbelegt; dadurch liegen viele historische Buchungen vor der Kundenerstellung. Das Million-Zeilen-Profil hat weiterhin nur 4.401 Buchungen und 400 Veranstaltungen. Die Last ist deshalb für Inventar und Rechnungen aussagekräftiger als für Buchungsskalierung.

## Nachvollziehbarkeit und Grenzen

Je Profil: `daten/` und `csv_sha256.json`, exakte SQL-Dateien, `Q*_ergebnis.csv`, `integritaet.csv`, `negativtests.json`, `indizes.csv`, `messungen.json` und die Rohprotokolle der drei Reihen. `abschlusspruefung.json` bestätigt unveränderte Tabellenzahlen, je 60 Originalindizes, aktive Trigger und null zurückgebliebene Testindizes. Die vorgefundene lokale Datenbank enthält weiterhin 2.000 Kunden und 2.030 Buchungen.

Alle Profile weichen bei `customers.csv` von den älteren Paket-Hashes ab; die übrigen 15 CSV-Dateien stimmen je Profil überein. Bibliotheksversionen, Isolierung und Messverfahren sind in `../rahmenbedingungen/RAHMENBEDINGUNGEN.md` dokumentiert. RLS-Anwendungsrollen, Kaltcache, randomisierte A/B/A-Reihenfolge, Dauerlast und ein produktiver Netzwerkweg wurden nicht geprüft.

Die vorhandenen Paketberichte wurden nicht überschrieben; dieser Ordner ergänzt sie um tatsächlich ausgeführte PostgreSQL-Tests.
