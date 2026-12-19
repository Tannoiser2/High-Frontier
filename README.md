# High Frontier 4 All — versione digitale

Conversione digitale in Godot 4.7 di **High Frontier 4 All** di Phil Eklund (Ion Game Design / Sierra Madre Games):
la corsa allo sfruttamento del sistema solare nel prossimo secolo.

Si gioca qui: https://tannoiser2.github.io/High-Frontier/

## Cosa c'è

- **Gioco base (Core)** completo: aste dei brevetti, mercato, lanci, assemblaggio dei razzi, rifornimenti ISRU e in fabbrica,
  prospezione, industrializzazione, produzione e consegna delle carte nere, colonie, Glorie ed Eroismi, reati, eventi
  del ciclo solare, punteggio finale.
- **Il programma fa tutti i calcoli**: striscia della massa bagnata, classi di peso, spinta netta con postcombustione,
  modificatori solari, Powersat e supporti, catene di supporto e therm, percorsi ottimali sulla mappa (piroette,
  sorvoli, aerofrenate, atterraggi e decolli a motore o assistiti, comete sinodiche, fasce di radiazione), pericoli e FINAO.
- **Mappa originale** del sistema solare con 997 punti e 186 siti (dati della Gazzetta ufficiale).
- **Carte originali** con le scritte principali in italiano (tipo, massa, resistenza, nome, abilità, privilegi);
  ingrandendo una carta si legge la descrizione completa in italiano.
- **Avversari del computer**, partita **online** (Firebase, progetto condiviso della ludoteca, radice `highfrontier`)
  con giocatori da casa e **smartphone via QR code** (pagina leggera `telefono.html`, senza mappa).
- **Tutorial** guidato (la prima missione della NASA al polo nord di Marte) e **regolamento completo** in italiano.
- Salvataggio automatico (anche su Firebase) e ripresa dal menu.

In programma: i moduli (Terawatt, Colonizzazione, Conflitto…), un'IA più forte, la ricerca e la scienza.

## Struttura

- `scripts/dati.gd` — dati del gioco (mappa, carte, striscia del carburante, costanti).
- `scripts/navigazione.gd` — supporti, catene, spinta netta e calcolo dei percorsi.
- `scripts/regole.gd` — motore delle regole (stato serializzabile in JSON, dadi con stato salvato).
- `scripts/ia.gd` — giocatore del computer.
- `scripts/comandi.gd` — elenco delle azioni possibili (per il computer e per i telefoni).
- `scripts/main.gd`, `scripts/mappa_vista.gd` — interfaccia; `scripts/tutorial.gd`, `scripts/regolamento.gd`.
- `web/` — pagina del gioco, ponte JavaScript (Firebase, QR, suoni) e pagina dei telefoni.
- `tests/` — prove senza grafica: `godot --headless -s tests/sim.gd -- 3 2 4` (partite automatiche),
  `tests/tutorial.gd`, `tests/missione.gd`.
- `tools/costruisci_web.sh` (versione web), `tools/controlla_glifi.py` (niente quadratini), `tools/foto.sh` (screenshot).

## Pubblicazione

Si pubblica a mano (Actions → *Pubblica* → *Run workflow*) o con un commit che contiene `[pubblica]`.
La ludoteca privata su Cloudflare la pubblica il repository della ludoteca.

## Crediti

- Gioco originale: Phil Eklund, Ion Game Design, Sierra Madre Games. Grafica delle carte e della mappa dal modulo
  Tabletop Simulator della comunità; uso personale per la ludoteca.
- Il grafo delle traiettorie della mappa è ricavato dal progetto **hf-mission-planner** di nornagon
  (https://github.com/nornagon/hf-mission-planner), rilasciato con licenza **AGPL-3.0**: i dati derivati
  (`assets/dati/mappa.json`) restano sotto la stessa licenza.
- Font: Michroma e Saira (SIL Open Font License, vedi `assets/font/OFL.txt`).
