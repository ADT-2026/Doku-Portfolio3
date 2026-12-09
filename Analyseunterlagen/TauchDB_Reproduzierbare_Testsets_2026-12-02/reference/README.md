# Historische Referenzmessungen (nicht frisch erzeugt)

Diese drei Dateien stammen **unverändert** aus `SQL_Tests_2026-12-02.zip`, dem hochgeladenen lokalen PostgreSQL-17.11-Benchmark vom 02.12.2026. Sie sind nur zum methodischen und zahlenmäßigen Abgleich gedacht.

Lokale Messungen sind **nicht** gleichzusetzen mit den späteren gehosteten Supabase-Messungen: anderer Server, Datensatz und Plancache.

- `original_lokal_lesezeiten_2026-12-02.csv`: sieben Abfragen pro Profil.
- `original_lokal_indexvergleich_2026-12-02.csv`: drei Indexkandidaten.
- `original_lokal_auswertung_2026-12-02.md`: methodische Beschreibung und Hauptresultate.

Die neue Serie schreibt die **neuen** Originalrohdaten nach `results/<profil>/` und überschreibt die Referenzen nicht.
