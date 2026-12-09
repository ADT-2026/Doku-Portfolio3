"""Grafik aus messwerte.csv; benoetigt matplotlib (Lauf: Python 3.9, matplotlib 3.9.4)."""
import csv
from pathlib import Path

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

root = Path(__file__).resolve().parent
with (root / 'messwerte.csv').open() as file:
    rows = list(csv.DictReader(file))
profiles = ['standard_29k','geraete_100k','betrieb_157k','geraete_1m','betrieb_100k_buchungen']
labels = ['Standard 29k','Geräte 100k','Betrieb 157k','Geräte 1 Mio.','111.197 Buchungen']
queries = [('customer_history','Q1 Kundenhistorie'),
           ('upcoming_sessions_capacity','Q2 Kursbelegung'),
           ('unpaid_overdue_invoices','Q4 Offene Rechnungen')]
fig, axes = plt.subplots(1, 3, figsize=(13, 4.7), sharey=True)
for ax, (query, title) in zip(axes, queries):
    values = [float(next(r['faktor'] for r in rows if r['profil']==p and r['abfrage']==query)) for p in profiles]
    ax.set_xscale('log')
    ax.axvline(1, color='#8c8c8c', linewidth=1)
    for y, value in enumerate(values):
        ax.plot([1,value],[y,y],color='#2477a8',linewidth=2)
        ax.scatter([value],[y],color='#2477a8',s=30,zorder=3)
        ax.annotate(f'{value:.2f}×'.replace('.',','),(value,y),xytext=(7,0),
                    textcoords='offset points',va='center',fontsize=10)
    ax.set_xlim(.8, 460)
    ax.set_xticks([1,10,100], ['1×','10×','100×'])
    ax.minorticks_off()
    ax.set_yticks(range(len(labels)), labels)
    ax.set_title(title, fontsize=12, pad=15)
    ax.set_xlabel('Beschleunigungsfaktor · logarithmische Achse',fontsize=9,labelpad=10)
    ax.grid(axis='x',alpha=.15)
    ax.spines[['top','right','left']].set_visible(False)
    ax.tick_params(axis='y',length=0,pad=10)
axes[0].invert_yaxis()
fig.suptitle('Indexnutzen im lokalen Warmcache-Test',fontsize=16,x=.13,ha='left',y=.99)
fig.text(.13,.01,'Konservative Baseline: min(A1, A2) / B · 3 Reihen × 30 Messungen nach je 5 Warmups · PostgreSQL 17.11 · 05.12.2026',fontsize=9)
fig.tight_layout(rect=(0,.06,1,.94),w_pad=2)
fig.savefig(root/'indexnutzen.png',dpi=180,bbox_inches='tight')
fig.savefig(root/'indexnutzen.svg',bbox_inches='tight')
