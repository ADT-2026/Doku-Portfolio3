# TauchDB – Dokumentation Portfolio 3

Diese Dokumentation behandelt ausschließlich den **Verbesserungsteil**: passende Testdaten, SQL-Abfrageoptimierung, Indexanalyse sowie Schreiblast und Wirtschaftlichkeit. Sie ersetzt die zuvor aus Doku 1 kopierten Inhalte.

Grundlage ist die [Verbesserungspräsentation](Analyseunterlagen/Praesentation/TauchDB_Verbesserungen.html). Die benötigten Berichte und Messnachweise sind im neuen Unterordner [Analyseunterlagen](Analyseunterlagen/README.md) mit Quellenübersicht zusammengestellt.

Die Abschnitte folgen der Rollenaufteilung der Präsentation:

| Person | Autor | Abschnitt |
| --- | --- | --- |
| 1 | Silas Germer | Testdaten und Generator |
| 2 | Manuel Stöth | SQL-Abfrageoptimierung |
| 3 | Nikolas Keller | Indexanalyse und umgesetzte Änderungen |
| 4 | Jakob Hämmelmann | Schreiblast und Wirtschaftlichkeit |

`main.tex` bindet die vier Dateien in `subpapers/` ein. Die Bibliografie enthält die externe Quelle zur Supabase-Spezifikation. Cloud- und lokale Messungen werden getrennt eingeordnet; die spätere Indexmigration wird als Implementierungsnachweis berücksichtigt.

Zum Kompilieren werden Python 3 sowie eine TeX-Installation mit `pdflatex` und `biber` im PATH benötigt, beispielsweise MacTeX, TeX Live oder MiKTeX.

- macOS/Linux: `./compile.sh` oder `bash compile.sh`
- Windows (CMD): `compile.bat`
- Windows (PowerShell): `./compile.ps1`
- Direkt mit Python: `python3 compile.py` (unter Windows gegebenenfalls `py -3 compile.py`)

Alle Einstiegsskripte verwenden `compile.py` für die Folge `pdflatex → biber → pdflatex → pdflatex` und erstellen `main.pdf`. Bei einem fehlgeschlagenen Schritt brechen sie mit einem Fehlercode ab. Hilfsdateien werden nach erfolgreichem Build gelöscht; mit `--no-clean-after` bleiben sie zur Kontrolle erhalten.
