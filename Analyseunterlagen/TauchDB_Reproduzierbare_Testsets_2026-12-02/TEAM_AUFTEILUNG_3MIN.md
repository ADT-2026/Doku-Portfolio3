# Vorschlag: 4 Personen × maximal 3 Minuten

Die Ergebnisse im Vortrag **nur verwenden, wenn das zugehörige Testset erfolgreich wiederholt wurde**. Pro Person maximal zwei Folien, jeweils 2:30–2:45 Minuten Sprechzeit.

| Person / Rolle | Eigentümerschaft | Wiederholbare Testsets | Kernfrage im Vortrag |
|---|---|---|---|
| **Person 1 – Testdaten und Datenqualität** | Generator/Skalierung | T01, T02, T03, T04, T05 | Sind die Profile ausreichend groß und realistisch? |
| **Person 2 – SQL-Optimierung** | EXPLAIN / Rewrite | T06, T07, T10 | Warum hilft „LIMIT vor JOIN“ ohne neuen Index? |
| **Person 3 – Indexanalyse** | B-Tree / GiST / Partial | T08, T11, T12 | Welche Indizes verbessern was – und welche nicht? |
| **Person 4 – Schreiblast und Wirtschaftlichkeit** | Inserts, Parallelität, Gesamtempfehlung | T09, T11, T12 | Lohnt sich die Optimierung im Betrieb einer Tauchschule? |

## Zeitplan je Person

- **0:00–0:25**: Fachliche Frage und getesteter Geschäftsprozess
- **0:25–1:15**: Testverfahren und Messergebnis (ein Diagramm / höchstens zwei Kennzahlen)
- **1:15–2:15**: Einordnung mit Ausführungsplan, Indexkosten oder Datenqualität
- **2:15–2:45**: Entscheidung: implementieren, bedingt sinnvoll oder nicht wirtschaftlich

**Nicht tun:** Die Performancefaktoren aus der Supabase-Free-Instanz mit den lokalen Docker-Laufzeiten in eine gemeinsame Rangliste mischen. Die Systeme unterscheiden sich bei CPU, Cache und Datensatzverteilung.
