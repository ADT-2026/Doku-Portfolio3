# Analyseunterlagen für Doku 3 – Verbesserungsteil

Zusammengestellt am 09.12.2026. Inhaltliche Grundlage ist ausschließlich die [Präsentation TauchDB – Verbesserungen](Praesentation/TauchDB_Verbesserungen.html) mit neun Folien. Die aus Doku 1 übernommenen `subpapers/`, das bisherige `main.tex` und die bisherige Bibliografie sind keine inhaltlichen Quellen für diese neue Dokumentation. Sie wurden bei dieser Zusammenstellung nicht ausgewertet oder überschrieben.

## Einstieg und wichtigste Berichte

| Unterlage | Verwendung |
| --- | --- |
| [Verbesserungspräsentation](Praesentation/TauchDB_Verbesserungen.html) | Maßgebliche Themenfolge; im Browser öffnen. `N` zeigt Sprechernotizen, `Q` Quellen und Messbedingungen. |
| [Supabase-Benchmarkbericht, PDF](TauchDB_Portfolio3_Analysepaket_2026-12-02%20%281%29/Portfolio3_Benchmarkbericht_2026-12-02.pdf) · [Markdown](TauchDB_Portfolio3_Analysepaket_2026-12-02%20%281%29/Portfolio3_Benchmarkbericht_2026-12-02.md) | SQL-Rewrites, reale Rechnungsbatches und Wirtschaftlichkeit; Messstand 02.12.2026. |
| [Integrationsbericht, PDF](Ergaenzende_Berichte/Portfolio3_Integrationsbericht_2026-12-02.pdf) | In der Präsentation ausdrücklich zitierte ergänzende Quelle für Kursabfrage, Geräteverfügbarkeit und monatliche Rechnungsbeträge. |
| [Lokale Indexanalyse](TauchDB/analysen/indexanalyse_2026-12-05/INDEXANALYSE.md) · [Word-Fassung](TauchDB/analysen/indexanalyse_2026-12-05/TauchDB_Indexentscheidung_2026-12-05.docx) | A/B/A-Vergleiche, Indexnutzen, Speicher-/Schreibkosten und Entscheidungen; Messstand 05.12.2026. |
| [Indexmigration vom 07.12.2026](TauchDB/db/prisma/migrations/20261207180000_optimise_workload_indexes/migration.sql) | Implementierungsnachweis: zwei neue Indizes und Entfernung der zwei doppelten Rechnungsindizes. |
| [Generator-/Performancebericht, PDF](TauchDB_Portfolio3_Analysepaket/TauchDB_Portfolio3_Performancebericht.pdf) · [Markdown](TauchDB_Portfolio3_Analysepaket/TauchDB_Portfolio3_Performancebericht.md) | Ergänzende historische Grundlage zur Testdatengenerierung, Reproduzierbarkeit und Datenqualität; SQL-Messungen waren bei diesem frühen Bericht noch offen. |

## Zuordnung zur Präsentation

| Folien | Thema der neuen Doku | Quellen und Nachweise |
| --- | --- | --- |
| 1–2 | Ziel der Optimierung und passende Testdaten | Präsentation; [Generator-Messungen](Praesentation/Pruefung/benchmark_weitere_datenbankfunktionen.json); [Validierungsstatus der fünf lokalen Profile](TauchDB_Reproduzierbare_Testsets_2026-12-02/VALIDIERUNGSSTATUS.md); Generatorbericht. |
| 3–5 | SQL-Optimierung: LIMIT vor JOIN, Zeitintervalle, Monatsaggregation | Supabase-Benchmarkbericht, Abschnitte 2 und 3.1; Integrationsbericht, Ergebnistabelle und Erläuterungen; `benchmark_queries.sql` und `benchmark_rohdaten.json` im Supabase-Analysepaket. |
| 6–7 | Bestehende Indizes und gezielte Änderungen | Lokale Indexanalyse mit `messwerte.csv`, `indexkosten.csv`, Grafiken und `nachweise.json`; Originalmigrationen und Indexmigration im mitkopierten TauchDB-Verzeichnis. |
| 8–9 | Schreiblast, Wirtschaftlichkeit und Entscheidung | Supabase-Benchmarkbericht, Abschnitt 3.5 und Abschnitte 7–9; ergänzend Kostenbetrachtung der lokalen Indexanalyse. |

## Messnachweise und ergänzende Unterlagen

- `TauchDB_Reproduzierbare_Testsets_2026-12-02/results/`: vorhandene lokale Messprotokolle aller fünf Profile, A/B/A-Rohdaten, SQL-Abfragen, Kurzberichte, Profilinformationen und Integritäts-/Negativtestnachweise. Die großen generierten CSV-Datensätze aus `data/` sind nicht kopiert.
- `TauchDB_Reproduzierbare_Testsets_2026-12-02/sql/`: SQL für Workloads, Rewrites, Index- und Konsistenzanalysen. `scripts/indexanalyse.py` dokumentiert das ergänzende A/B/A-Verfahren. Diese Quellensammlung ist kein vollständiges ausführbares Testpaket; die ursprünglichen Ausführungsanleitungen beziehen sich auf das Originalpaket im ADT-Verzeichnis.
- `TauchDB_Portfolio3_Analysepaket_2026-12-02 (1)/`: Supabase-Bericht einschließlich Rohdaten, Query-SQL, Abbildungen und Generator-Prüfnachweisen; ohne den großen CSV-Bestand.
- `TauchDB_Portfolio3_Analysepaket/`: früher Generatorbericht mit Abbildungen, Datensatzprüfung und Reproduzierbarkeitsnachweisen.
- `SQL_Tests_2026-12-02/`: ergänzende frühere lokale Ergebnisauswertung, Messbedingungen, Übersichtstabellen und Test-SQL. Die spätere Indexanalyse vom 05.12. ist für die Faktoren auf Folie 7 maßgeblich.
- [Quellenmanifest](QUELLENMANIFEST.json): Herkunft und SHA-256-Prüfsummen jeder kopierten Datei. Die originale Ordnerstruktur ist für Quellenpfade weitgehend erhalten.

## Inhaltliche Grenzen für die neue Doku

Die Doku behandelt Testdaten nur als Grundlage der Verbesserung, danach SQL-Optimierung, Indexanalyse sowie Schreiblast und Wirtschaftlichkeit. Allgemeine Projektbeschreibung, vollständiges Datenmodell und Implementierungsdarstellung aus Doku 1 gehören nicht als eigene Hauptteile hinein.

Supabase- und lokale Docker-Messungen sind getrennte Versuche mit unterschiedlichen Datenbeständen und Messbedingungen. Für Folie 7 gelten die lokalen Werte: Kundenhistorie 2,1185 → 0,0110 ms im Buchungsprofil; offene Rechnungen 4,9240 → 0,0240 ms im Geräteprofil. Der Rechnungsbatch aus Folie 8 ist eine Schreibreferenz und belegt keine isolierte zusätzliche Schreiblast der neuen Indizes.

Die Berichte bleiben historische Originale. Aussagen wie „noch nicht umgesetzt“ beschreiben ihren jeweiligen Stand; die spätere Migration belegt den Code im Repo, keinen externen Deploymentstatus. Die ältere Datei `TEAM_AUFTEILUNG_3MIN.md` ist nur historisches Begleitmaterial; für die Themenfolge und Vortragsaufteilung ist die aktuelle Verbesserungspäsentation maßgeblich.

Nur in der kopierten Präsentation wurde der absolute Downloads-Link zum Integrationsbericht durch einen relativen Link zur mitkopierten PDF ersetzt. Alle übrigen kopierten Quelldateien sind unverändert. Absolute Originalpfade und Links zu nicht mitkopierten Werkzeugen können in historischen Berichten weiterhin vorkommen.
