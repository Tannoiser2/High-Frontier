#!/usr/bin/env python3
"""Controlla che ogni carattere usato nei testi del gioco esista nei font (niente quadratini).

Uso: python3 tools/controlla_glifi.py
Legge tutti i testi di scripts/*.gd, dei dati delle carte e delle pagine web (gioco e telefono) e li confronta
con i font dei testi (Saira Semi Condensed normale e grassetto; Michroma dei titoli ha Saira come riserva).
Esce con errore se manca qualcosa.
"""
import glob, os, sys, json
from fontTools.ttLib import TTFont

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
testo = ''
for f in glob.glob(R + '/scripts/*.gd'):
    src = open(f, encoding='utf-8').read()
    testo += '\n'.join(l for l in src.splitlines() if not l.strip().startswith('#'))
for f in [R + '/web/shell.html', R + '/web/telefono.html']:
    testo += open(f, encoding='utf-8').read()
testo += json.dumps(json.load(open(R + '/assets/dati/mappa.json', encoding='utf-8')), ensure_ascii=False)
caratteri = set(testo) - set('\n\t\r')
errori = 0
for font in [R + '/assets/font/SairaSemiCondensed-Regular.ttf', R + '/assets/font/SairaSemiCondensed-Bold.ttf']:
    cmap = TTFont(font).getBestCmap()
    manca = sorted(ch for ch in caratteri if ord(ch) not in cmap and ord(ch) > 31)
    nome = os.path.basename(font)
    if manca:
        print(f'{nome}: mancano {"".join(manca)!r} ' + ' '.join(f'U+{ord(c):04X}' for c in manca))
        errori += 1
    else:
        print(f'{nome}: tutti i {len(caratteri)} caratteri ci sono')
sys.exit(1 if errori else 0)
