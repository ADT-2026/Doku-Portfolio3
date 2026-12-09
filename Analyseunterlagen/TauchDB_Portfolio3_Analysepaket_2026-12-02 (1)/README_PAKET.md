# Analysepaket TauchDB Portfolio 3 – 2. Dezember 2026

**Enthalten**

- `Portfolio3_Benchmarkbericht_2026-12-02.pdf` – abgabefertiger technischer Bericht.
- `Portfolio3_Benchmarkbericht_2026-12-02.md` – editierbarer ausführlicher Bericht.
- `benchmark_rohdaten.json` – echte, einzeln erfasste PostgreSQL-Execution-Zeiten (mit Medianen) und Datensatzinventar.
- `benchmark_queries.sql` – lesende SQL-Abfragen zum Nachvollziehen der Messungen.
- `integrity_checks.sql` – lesende SQL-Integritätschecks.
- `plots/` – Grafiken zu Query-Optimierung und A/B/A-Indexvergleich.
- `generator_reproducibility.json` – SHA-256-Nachweise zu den 16 mit Python erzeugten CSVs.
- `python_generator_250k_profile/` – 240.603 lokale CSV-Testdatensätze, Manifest und Offline-Prüfbericht.
- `tauchdb_generator_v3.py`, `inspect_dataset.py` – geprüfte Originalskripte aus dem übergebenen Archiv.

**Achtung:** Die 240.603 Python-CSV-Zeilen wurden NICHT in den Live-PostgreSQL-Bestand importiert. Die dort liegenden 263.778 Zeilen wurden aus dem SQL-KI-Seed und SQL-generierten Massendaten aufgebaut. Keine echte PostgreSQL-COPY-Messung, keine echte Multi-Client-Konkurrenzmessung.

Der Supabase-Testserver befindet sich unter https://supabase.com/dashboard/project/dmnfppjwgwxyiyjaxpqv (Free, eu-central-1). Testindex nach Versuchen entfernt; Repo und andere Datenbanken nicht geändert.
