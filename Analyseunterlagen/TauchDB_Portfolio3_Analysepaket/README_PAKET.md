# TauchDB Portfolio 3 – Performanceanalyse (01.12.2026)

## Inhalt

- **TauchDB_Portfolio3_Performancebericht.pdf** – präsentations- und abgabefertiger, zwölfseitiger Bericht.
- **TauchDB_Portfolio3_Performancebericht.md** – editierbarer Bericht mit Quellenlinks und Abbildungen.
- `generation_repeat_results.json` – drei Generierungsläufe je Datensatzprofil, Ergebnis-Hashes.
- `dataset_audit.json` – Datensatzprofil, Tabelle nach Tabelle, Personalverteilung, Ausrüstungsstatus und Plausibilitätsbefunde.
- `reproducibility.json` – Vergleich der CSV-Hashes mit dem übergebenen Archiv.
- `plots/` – drei Abbildungen zum Datenmix, zur Lehrerverteilung und zur Generierungszeit.
- `Nachweise/` – je Profil Manifest, CSV-Validierungsprotokoll und SHA-256-Hashes der CSV-Tabellen; zusätzlich Negativtest eines kleinen Datensatzes.
- `benchmark_pg/` – isolierter PostgreSQL-17-Testaufbau, Python-Benchmark und Schritt-für-Schritt-Anleitung.

## Status und wissenschaftliche Grenze

**Tatsächlich ausgeführt:** Generierung/Validierung der Profile 29.462, 100.001, 156.778, 1.000.004 und weiterer Seed 99. Die 16 CSV-Dateien waren bei identischen Code-/Bibliotheksversionen über drei Wiederholungsläufe je Hauptprofil bytegleich. Python-Syntaxcheck des PostgreSQL-Runners und dessen Sicherheitsfilter erfolgreich.

**Noch nicht ausgeführt:** PostgreSQL-COPY, echte SQL-Ausführungspläne, Index-Vorher-Nachher-Messungen, Negativtests im PostgreSQL-Server, parallele DB-Abfragen. Die lokale Ausführungsumgebung enthält keinen PostgreSQL-Server und keinen Datenbanktreiber. Der mitgelieferte Runner ist dafür vorbereitet, ersetzt aber keine PostgreSQL-Testergebnisse.

## Datenschutz / Sicherheit

Das ZIP enthält **keine Verbindungsdaten** aus dem ursprünglichen Generatorarchiv. Die PostgreSQL-Testkonfiguration in `compose.yaml` betrifft ausschließlich einen lokalen Docker-Container auf `127.0.0.1:55432`. Keine Änderung an GitHub oder Supabase.

## Hinweis zu Rohdaten

Die insgesamt weit über 80 MiB großen CSV-Rohdaten sind aus Platzgründen nicht im Paket enthalten. Ihre tabellenspezifischen SHA-256-Prüfsummen und alle Erzeugungsparameter liegen in `Nachweise/`; sie sind mit dem Generator reproduzierbar.
