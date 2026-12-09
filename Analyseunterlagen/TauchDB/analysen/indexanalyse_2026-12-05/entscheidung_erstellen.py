"""Erstellt das Entscheidungsdokument aus den verifizierten lokalen Messdaten."""
import csv
import json
from decimal import Decimal
from pathlib import Path

from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.opc.constants import RELATIONSHIP_TYPE as RT
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parent
ADT = ROOT.parents[2]
PROFILES = ['standard_29k', 'geraete_100k', 'betrieb_157k', 'geraete_1m', 'betrieb_100k_buchungen']
LABELS = ['Standard 29k', 'Geräte 100k', 'Betrieb 157k', 'Geräte 1 Mio.', '111.197 Buchungen']
SHORT = ['Standard\n29k', 'Geräte\n100k', 'Betrieb\n157k', 'Geräte\n1 Mio.', '111.197\nBuchungen']
with (ROOT / 'messwerte.csv').open() as f:
    READS = {(r['profil'], r['abfrage']): r for r in csv.DictReader(f)}
with (ROOT / 'indexkosten.csv').open() as f:
    COSTS = {r['profil']: r for r in csv.DictReader(f)}
EVIDENCE = json.loads((ROOT / 'nachweise.json').read_text())
WRITES = {r['profile']: r for r in EVIDENCE['profiles']}
RAW = {p: json.loads((ADT / 'TauchDB_Reproduzierbare_Testsets_2026-12-02/results' / p /
                     'indexanalyse_warm_2026-12-05.json').read_text()) for p in PROFILES}


def de(value, places=0, signed=False):
    value = Decimal(str(value))
    out = f'{value:+,.{places}f}' if signed else f'{value:,.{places}f}'
    return out.replace(',', '~').replace('.', ',').replace('~', '.').replace('-', '−')


doc = Document()
sec = doc.sections[0]
sec.page_width, sec.page_height = Inches(8.5), Inches(11)
sec.top_margin = sec.bottom_margin = sec.left_margin = sec.right_margin = Inches(1)
sec.header_distance = sec.footer_distance = Inches(.45)
for name in ['Normal', 'Title', 'Heading 1', 'Heading 2', 'Caption', 'Header', 'Footer']:
    s = doc.styles[name]
    s.font.name = 'Times New Roman'
    s.font.color.rgb = RGBColor(0, 0, 0)
    rpr = s.element.get_or_add_rPr()
    fonts = rpr.find(qn('w:rFonts'))
    if fonts is not None:
        for attr in ['asciiTheme', 'hAnsiTheme', 'eastAsiaTheme', 'cstheme']:
            fonts.attrib.pop(qn('w:' + attr), None)
        for attr in ['ascii', 'hAnsi', 'eastAsia', 'cs']:
            fonts.set(qn('w:' + attr), 'Times New Roman')
normal = doc.styles['Normal']
normal.font.size = Pt(12)
normal.paragraph_format.line_spacing = 1.1
normal.paragraph_format.space_after = Pt(6)
normal.paragraph_format.widow_control = True
doc.styles['Title'].font.size = Pt(18)
doc.styles['Title'].paragraph_format.space_after = Pt(8)
for border in doc.styles['Title'].element.xpath('./w:pPr/w:pBdr/w:bottom'):
    border.set(qn('w:val'), 'nil')
for name, size in [('Heading 1', 15), ('Heading 2', 12)]:
    style = doc.styles[name]
    style.font.size = Pt(size)
    style.font.bold = True
    style.paragraph_format.space_before = Pt(12)
    style.paragraph_format.space_after = Pt(6)
    style.paragraph_format.keep_with_next = True
footer = sec.footer.paragraphs[0]
footer.alignment = WD_ALIGN_PARAGRAPH.CENTER
footer.paragraph_format.space_after = Pt(0)
run = footer.add_run('TauchDB, Indexentscheidung vom 05.12.2026    ')
run.font.size = Pt(9)
field = OxmlElement('w:fldSimple')
field.set(qn('w:instr'), 'PAGE')
footer._p.append(field)


def p(text, bold=False, small=False):
    para = doc.add_paragraph()
    run = para.add_run(text)
    run.bold = bold
    if small:
        run.font.size = Pt(10)
    return para


def heading(text, level=1):
    return doc.add_heading(text, level)


def table(headers, rows, widths, numeric=(), fontsize=10.5):
    t = doc.add_table(rows=1, cols=len(headers))
    t.autofit = False
    for col, width in zip(t.columns, widths):
        col.width = Inches(width)
    for i, label in enumerate(headers):
        t.rows[0].cells[i].text = label
    for row in rows:
        cells = t.add_row().cells
        for cell, value in zip(cells, row):
            cell.text = str(value)
    borders = OxmlElement('w:tblBorders')
    for edge in ['top', 'left', 'bottom', 'right', 'insideH', 'insideV']:
        el = OxmlElement('w:' + edge)
        for key, value in [('val', 'single'), ('sz', '4'), ('color', 'D9D9D9')]:
            el.set(qn('w:' + key), value)
        borders.append(el)
    t._tbl.tblPr.append(borders)
    for ri, row in enumerate(t.rows):
        trpr = row._tr.get_or_add_trPr()
        trpr.append(OxmlElement('w:cantSplit'))
        if ri == 0:
            trpr.append(OxmlElement('w:tblHeader'))
        for ci, cell in enumerate(row.cells):
            cell.width = Inches(widths[ci])
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            margins = OxmlElement('w:tcMar')
            for edge in ['top', 'left', 'bottom', 'right']:
                e = OxmlElement('w:' + edge)
                e.set(qn('w:w'), '65')
                e.set(qn('w:type'), 'dxa')
                margins.append(e)
            cell._tc.get_or_add_tcPr().append(margins)
            if ri == 0:
                shade = OxmlElement('w:shd')
                shade.set(qn('w:fill'), 'EAEAEA')
                cell._tc.get_or_add_tcPr().append(shade)
            for para in cell.paragraphs:
                para.paragraph_format.space_after = Pt(2)
                para.paragraph_format.line_spacing = 1.0
                if ci in numeric:
                    para.alignment = WD_ALIGN_PARAGRAPH.RIGHT
                if ri == 0:
                    para.paragraph_format.keep_with_next = True
                for run in para.runs:
                    run.font.name = 'Times New Roman'
                    run.font.size = Pt(fontsize)
                    run.bold = ri == 0
    doc.add_paragraph().paragraph_format.space_after = Pt(0)
    return t


def page(title):
    doc.add_page_break()
    h = heading(title)
    h.paragraph_format.space_before = Pt(0)


doc.add_heading('Entscheidung zur Indexoptimierung', 0)
p('TauchDB, 05.12.2026. Beschluss zur Umsetzung.', small=True)
p('Wir setzen die folgenden sieben Änderungen als gemeinsames Maßnahmenpaket um: '
  'Zwei gezielte Suchindizes kommen hinzu, fünf redundante Indizes entfallen. '
  'Damit werden Kundenhistorien und offene Rechnungen schneller abgerufen, während doppelte Suchstrukturen wegfallen.')
p('Ein Index ist ein zusätzliches Suchverzeichnis der Datenbank. Es beschleunigt passende Abfragen, '
  'benötigt aber Speicher und muss bei Änderungen mitgepflegt werden. Ein zusammengesetzter Index '
  'ordnet mehrere Spalten derselben Tabelle gemeinsam.')
heading('Die beschlossenen Änderungen', 2)
actions = [
    ('1', 'bookings_customer_booked_at_id_idx', 'Ergänzen', 'Kundenhistorie aller Buchungsstatus schneller finden, neueste Buchungen zuerst.'),
    ('2', 'invoices_unpaid_due_at_id_idx', 'Ergänzen', 'Die ersten 100 offenen, überfälligen Rechnungen in Fälligkeitsreihenfolge abrufen.'),
    ('3', 'invoices_booking_id_idx', 'Entfernen', 'Doppelte Suche nach Buchung; der vorhandene eindeutige Index bleibt.'),
    ('4', 'invoices_rental_id_idx', 'Entfernen', 'Doppelte Suche nach Miete; der vorhandene eindeutige Index bleibt.'),
    ('5', 'equipment_rentals_allocation_id_allocation_type_key', 'Entfernen', 'Redundanter zusammengesetzter Index für Ausrüstungsmieten.'),
    ('6', 'equipment_assignments_allocation_id_allocation_type_key', 'Entfernen', 'Redundanter zusammengesetzter Index für Ausrüstungszuweisungen.'),
    ('7', 'equipment_maintenance_allocation_id_allocation_type_key', 'Entfernen', 'Redundanter zusammengesetzter Index für Wartungen.'),
]
display_actions = [(n, name.replace('_allocation_id_allocation_type_key', '_\nallocation_id_allocation_type_key'), action, purpose)
                   for n, name, action, purpose in actions]
table(['Nr.', 'Indexname', 'Aktion', 'Zweck'], display_actions, [.3, 2.45, .68, 3.07], fontsize=10)
p('Index 1 dient Q1, der Kundenhistorie, und kombiniert customer_id, booked_at absteigend und id absteigend auf bookings. '
  'Index 2 dient Q4, der Rechnungsliste, und kombiniert due_at und id auf invoices; er enthält nur Zeilen mit paid_at IS NULL. '
  'Das ist ein partieller B-Tree-Index, also ein Suchverzeichnis für einen Teil der Tabelle.', small=True)
p('Bei Rechnungen bleiben invoices_booking_id_key und invoices_rental_id_key erhalten. '
  'Diese UNIQUE-Indizes ermöglichen dieselbe Suche und verhindern zusätzlich doppelte Rechnungszuordnungen.', small=True)
p('In den drei Detailtabellen bleibt die Belegungsnummer allocation_id eindeutig. '
  'Ein weiterer eindeutiger Index auf Belegungsnummer und Belegungsart ist deshalb redundant. '
  'Insgesamt sinkt der Indexbestand von 60 auf 57.', small=True)
p('Die Größenangaben 29k, 100k, 157k und 1 Mio. bezeichnen Gesamtzeilen aller Tabellen. '
  'Das letzte Profil enthält 111.197 Buchungen bei 302.698 Gesamtzeilen. '
  'Das Millionprofil enthält dagegen nur 4.401 Buchungen und 217.004 Rechnungen.', small=True)

page('Zeitgewinn beim Abrufen')
p('Die Kundenhistorie zeigt die neuesten 50 Buchungen eines Kunden einschließlich Stornierungen. '
  'Die Rechnungsliste zeigt die ersten 100 unbezahlten, überfälligen Rechnungen. '
  'Die folgenden Werte gelten jeweils für einen vollständigen Aufruf dieser Abfrage.')
p('Gemessen wurde lokal mit warmem Cache: Daten waren bereits im Arbeitsspeicher. '
  'Je Variante wurden fünf Aufwärmaufrufe verworfen und dreimal 30 Aufrufe ausgewertet. '
  'Angegeben sind Mediane der serverseitigen Ausführungszeit in Millisekunden (ms). '
  'Netzwerk, Anwendung und Ergebnisübertragung sind darin nicht enthalten.', small=True)
heading('1. Kundenhistorie über alle Buchungsstatus', 2)
rows = []
for profile, label in zip(PROFILES, LABELS):
    r = READS[profile, 'customer_history']
    rows.append([label, de(r['baseline_konservativ_ms'],4), de(r['B_ms'],4), de(r['ersparnis_ms'],4), de(r['faktor'],1)+'×'])
table(['Datenbestand', 'Bisher [ms]', 'Mit Index [ms]', 'Gespart [ms]', 'Faktor'], rows,
      [1.73, 1.16, 1.16, 1.16, 1.29], numeric=(1,2,3,4), fontsize=11)
p('Bei 111.197 Buchungen sinkt die Laufzeit von 2,1185 auf 0,0110 ms. '
  'Das spart 2,1075 ms pro Abruf. Der Index vermeidet das Durchsuchen der gesamten Buchungstabelle; '
  'eine kleine Sortierung bleibt in den gemessenen Plänen erhalten.')
p('Für eine Liste ausschließlich aktiver Buchungen sind bestehende partielle Indizes bereits schnell. '
  'Der neue Index wird für die vollständige Historie einschließlich Stornierungen ergänzt.', small=True)
heading('2. Offene und überfällige Rechnungen', 2)
rows = []
for profile, label in zip(PROFILES, LABELS):
    r = READS[profile, 'unpaid_overdue_invoices']
    rows.append([label, de(r['baseline_konservativ_ms'],4), de(r['B_ms'],4), de(r['ersparnis_ms'],4), de(r['faktor'],1)+'×'])
table(['Datenbestand', 'Bisher [ms]', 'Mit Index [ms]', 'Gespart [ms]', 'Faktor'], rows,
      [1.73, 1.16, 1.16, 1.16, 1.29], numeric=(1,2,3,4), fontsize=11)
p('Im Millionprofil sinkt die Laufzeit von 4,9240 auf 0,0240 ms. '
  'Der Index liefert passende Rechnungen bereits sortiert und kann nach 100 Ergebnissen enden.')
p('Die fünf Löschungen schaffen keinen neuen Suchweg. Alle sieben Geschäftsabfragen lieferten '
  'bei den getrennten Entfernungsprüfungen weiterhin dieselben Ergebnisse. Eine eigene Änderung '
  'ihrer Lesezeit und das Gesamtpaket mit allen sieben Änderungen wurden nicht gemessen.', small=True)

page('Speicherbilanz des Gesamtpakets')
p('Alle Speicherwerte sind Gesamtgrößen der jeweiligen Indizes im ganzen Datenbestand, '
  'nicht Kosten pro Zeile. KiB bedeutet 1.024 Byte, MiB bedeutet 1.024 KiB. '
  'Die Größen wurden direkt an den lokalen Testdatenbanken gemessen.')
heading('Speicher je einzelner Maßnahme', 2)
p('Plus bedeutet zusätzlicher Speicher, Minus bedeutet frei werdender Speicher. '
  'Die Nummern entsprechen den vollständigen Indexnamen auf Seite 1.', small=True)
removal_names = [a[1] for a in actions[2:]]
storage_rows = []
for i, label in enumerate(['1  Q1 ergänzen', '2  Q4 ergänzen', '3  Rechnungsduplikat Buchung',
                           '4  Rechnungsduplikat Miete', '5  Detailindex Mieten',
                           '6  Detailindex Zuweisungen', '7  Detailindex Wartungen']):
    values = []
    for profile in PROFILES:
        if i < 2:
            key = 'historienindex_KiB' if i == 0 else 'rechnungsindex_KiB'
            value = Decimal(COSTS[profile][key])
        else:
            sizes = {x['name']: x['bytes'] for x in RAW[profile]['indexes_before']}
            value = -Decimal(sizes[removal_names[i-2]]) / 1024
        values.append(de(value, signed=True))
    storage_rows.append([label] + values)
table(['Maßnahme [KiB]']+SHORT, storage_rows, [2.05,.89,.89,.89,.89,.89], numeric=(1,2,3,4,5), fontsize=10.5)
heading('Neue Indizes und alle fünf Entfernungen zusammen', 2)
net_rows = []
for profile, label in zip(PROFILES, LABELS):
    r = COSTS[profile]
    added = Decimal(r['historienindex_KiB']) + Decimal(r['rechnungsindex_KiB'])
    freed = Decimal(r['doppelte_rechnungsindizes_KiB']) + Decimal(r['zusaetzliche_detailredundanz_KiB'])
    net = added-freed
    net_rows.append([label, de(added), de(freed), de(net, signed=True), de(net/1024,2,signed=True)])
table(['Datenbestand', 'Neu [KiB]', 'Entfällt [KiB]', 'Netto [KiB]', 'Netto [MiB]'], net_rows,
      [1.73,1.10,1.17,1.25,1.25], numeric=(1,2,3,4), fontsize=11)
p('Im Millionprofil kommen 1.416 KiB hinzu und 17.408 KiB entfallen. '
  'Netto werden 15.992 KiB beziehungsweise rund 15,62 MiB frei. '
  'Im buchungsintensiven Profil überwiegt dagegen der größere Historienindex: '
  'Hier sind netto 2.312 KiB beziehungsweise rund 2,26 MiB zusätzlich nötig.')
p('Der Speicherbedarf hängt von Anzahl und Verteilung der Buchungen, Rechnungen und Ausrüstungsbelegungen ab. '
  'Eine geringere Indexanzahl garantiert daher keine Speicherersparnis. '
  'Die Zahlen sind eine Rechnung aus den einzeln gemessenen Indexgrößen; der Speicherstand nach '
  'dauerhafter gemeinsamer Umsetzung wurde noch nicht gemessen.', small=True)

page('Schreibkosten und Umsetzung')
p('Neue Indizes verursachen Pflege bei Buchungen beziehungsweise offenen Rechnungen. '
  'Auch beim Bezahlen muss der Rechnungsindex angepasst werden. Die fünf Entfernungen '
  'sparen Pflege in Rechnungs- und Ausrüstungsdetailtabellen.')
heading('Gemessene Einzelbuchung mit Historienindex', 2)
write_rows = []
for profile, label in zip(PROFILES, LABELS):
    r = WRITES[profile]
    before = Decimal(str(r['write_baseline_client_ms']))
    after = Decimal(str(r['write_history_index_client_ms']))
    write_rows.append([label,de(before,5),de(after,5),de(after-before,5,signed=True)])
table(['Datenbestand', 'Ohne Q1 [ms]', 'Mit Q1 [ms]', 'Differenz [ms]'],write_rows,
      [2.12,1.46,1.46,1.46],numeric=(1,2,3),fontsize=11)
p('Im Profil mit 111.197 Buchungen wurde eine Differenz von +0,00427 ms beobachtet, '
  'also 4,27 Mikrosekunden pro Einzel-INSERT. Die Probe erfasst Clientzeit einschließlich '
  'Treiber, wird zurückgerollt und enthält keinen Commit. Sie verwirft selbst keine gesonderten '
  'Schreib-Warmups. Die kleinen Unterschiede sind keine belastbare allgemeine Schreibstrafe.',small=True)
heading('Gesamte Schreibzeitänderung ist noch nicht quantifiziert', 2)
p('Für den Rechnungsindex und die fünf Entfernungen fehlen isolierte Schreibzeitmessungen. '
  'Die Nettozeit des Gesamtpakets ist daher noch nicht quantifiziert. Die gemessenen Clientzeiten '
  'einzelner INSERTs und die serverseitigen Lesezeiten sind nicht direkt verrechenbar.')
heading('So wird der Beschluss umgesetzt', 2)
p('Eine neue Migration ergänzt die zwei Indizes und entfernt die fünf Redundanzen. '
  'Das Prisma-Modell wird angepasst. Bei den drei Detailtabellen werden etwaige zusammengesetzte '
  'ORM-Selektoren auf die weiterhin eindeutige allocation_id umgestellt.')
p('Die verbleibenden Rechnungs-UNIQUE-Indizes, UNIQUE(allocation_id) der Detailtabellen, '
  'der von Fremdschlüsseln benötigte Elternindex equipment_allocations_id_allocation_type_key '
  'sowie GiST- und partielle UNIQUE-Indizes für Geschäftsregeln bleiben erhalten.',small=True)
p('Danach werden Ergebnisgleichheit und Geschäftsregeln erneut geprüft. Eine Schreibmessung '
  'mit Aufwärmphase, Commit und allen sieben Änderungen ermittelt die Nettokosten. '
  'Der Kursindex wird nicht ergänzt.',small=True)
heading('Datengrundlage', 2)
p('Lokale Tests vom 05.12.2026, PostgreSQL 17.11, Repo-Stand 8db0b11. Je Profil bestanden '
  '12 Integritäts- und neun Negativtests. Lesewerte: A/B/A-Vergleich, kleinere Baseline. '
  'Die geprüften Kandidaten ix_analysis_history und ix_analysis_unpaid entsprechen '
  'den neuen Indexdefinitionen auf Seite 1.',small=True)
para = p('Quellen im selben Ordner: ',small=True)
for i, (label,target) in enumerate([('Indexanalyse','INDEXANALYSE.md'),('Lesemesswerte','messwerte.csv'),
                                  ('Indexkosten','indexkosten.csv'),('Prüfnachweise','nachweise.json')]):
    if i:
        para.add_run(', ').font.size = Pt(10)
    link = OxmlElement('w:hyperlink')
    link.set(qn('r:id'),para.part.relate_to(target,RT.HYPERLINK,is_external=True))
    run = OxmlElement('w:r')
    rp = OxmlElement('w:rPr')
    rf = OxmlElement('w:rFonts')
    rf.set(qn('w:ascii'),'Times New Roman');rf.set(qn('w:hAnsi'),'Times New Roman')
    rp.append(rf)
    sz = OxmlElement('w:sz');sz.set(qn('w:val'),'20');rp.append(sz)
    underline = OxmlElement('w:u');underline.set(qn('w:val'),'single');rp.append(underline)
    run.append(rp)
    text = OxmlElement('w:t');text.text = label;run.append(text)
    link.append(run);para._p.append(link)

doc.core_properties.title = 'Entscheidung zur Indexoptimierung der TauchDB'
doc.core_properties.subject = 'Zwei Indizes ergänzen, fünf redundante Indizes entfernen'
doc.core_properties.author = 'TauchDB Projektteam'
doc.core_properties.keywords = 'Indexanalyse, Entscheidung, Speicherbilanz, Lesezeiten, Schreibkosten'
OUTPUT = ROOT / 'TauchDB_Indexentscheidung_2026-12-05.docx'
doc.save(OUTPUT)
print(OUTPUT)
