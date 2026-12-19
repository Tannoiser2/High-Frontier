class_name Tutorial
extends RefCounted
## Partita guidata: la prima missione della NASA su Marte, passo per passo, con le regole e il perché delle scelte.
## Ogni passo: titolo, testo (BBCode), attesa = tipo di azione che fa proseguire ("" = pulsante Avanti), evidenzia = nodo.

const SEME := 7

static func nodo_marte() -> int:
	for n in Dati.siti:
		if Dati.nodi[n]["sito"]["en"] == "Mars: north pole":
			return n
	return -1

## stato iniziale: Stefano con l'equipaggio NASA, due avversari che nel tutorial restano a guardare
static func prepara() -> Dictionary:
	Dati.carica()
	var st := Regole.nuova_partita({"giocatori": [
		{"nome": "Stefano", "ia": false, "eq": "EQ02", "lato": "a"},
		{"nome": "Valentina", "ia": true, "eq": "EQ04", "lato": "a"},
		{"nome": "Wernher", "ia": true, "eq": "EQ05", "lato": "a"}], "seme": SEME, "cicli": 4, "eroismi": true})
	for i in 3:
		st["giocatori"][i]["tipo"] = "umano" if i == 0 else "ia"
		st["giocatori"][i]["slot"] = i
	st["corrente"] = 0
	st["primo"] = 0
	# le carte della missione: robonauta e raffineria già in mano (ricerca degli anni precedenti),
	# il propulsore in cima al suo mazzo e il reattore in cima al suo (arriverà in omaggio con l'asta)
	for id in ["RB08", "RE01", "PR07", "RF04"]:
		for m in st["mazzi"]:
			st["mazzi"][m].erase(id)
	st["mazzi"]["thruster"].push_front("PR07")
	st["mazzi"]["reactor"].push_front("RE01")
	st["giocatori"][0]["mano"] = ["RB08", "RF04"]
	st["giocatori"][0]["aqua"] = 22
	st["log"] = [{"a": 1, "t": "Tutorial: la prima missione della NASA verso il polo nord di Marte."}]
	return st

## per le prove: mette subito in LEO un razzo pronto
static func dai_razzo(r: Regole, i: int) -> void:
	var g := r.g(i)
	for id in ["RB08", "RE01", "PR07", "RF04"]:
		for m in r.s["mazzi"]:
			r.s["mazzi"][m].erase(id)
	g["mano"] = ["RB08", "RE01", "PR07", "RF04"]
	g["aqua"] = 30
	r.s["corrente"] = i
	r.applica({"t": "op_lancio", "carte": [{"id": "RB08"}, {"id": "RE01"}, {"id": "PR07"}, {"id": "RF04"}]}, i)
	var uids := []
	for c in r.pila(i, "leo")["carte"]:
		uids.append(c["u"])
	r.applica({"t": "trasferisci", "da": "leo", "a": "razzo", "carte": uids, "ft": 0}, i)
	r.applica({"t": "trasferisci", "da": "leo", "a": "razzo", "carte": [], "ft": 5, "carburante": true}, i)

const PASSI := [
{"titolo": "Benvenuto nello spazio", "testo": """Sei a capo del programma spaziale della [b]NASA[/b]. Il tuo equipaggio è in orbita bassa terrestre (LEO) e hai in tasca 22 Aqua (l'Aqua è la moneta del gioco: acqua, la risorsa più preziosa nello spazio). Nella partita vera si parte con 6 Aqua: nel tutorial ne hai di più per provare tutto, FINAO compreso.

[b]Obiettivo del tutorial[/b]: costruire un razzo, volare fino al [b]polo nord di Marte[/b], piantare un claim e costruire la prima fabbrica. In una partita vera è esattamente la prima cosa da fare: le fabbriche sono la base di tutto.

Gli avversari, Valentina e Wernher, nel tutorial restano a guardare.""", "attesa": ""},

{"titolo": "Lo schermo", "testo": """Al centro c'è la [b]mappa originale[/b] del sistema solare: trascinala per spostarla, usa la rotella (o due dita) per ingrandire, il tasto destro (o due dita che ruotano) per girarla. Tocca un punto per vederne nome e dati.

A sinistra: i [b]giocatori[/b] con il punteggio e i [b]brevetti in cima ai sei mazzi[/b] (sono le carte che si possono mettere all'asta).
A destra: la tua [b]plancia[/b], con le pile di carte nello spazio, e i comandi.
In basso: la tua [b]mano[/b] e il diario degli ultimi avvenimenti.

[b]Le carte sono i comandi[/b]: toccale per ingrandirle, leggerle in italiano e vedere cosa puoi farci.""", "attesa": ""},

{"titolo": "Il tuo equipaggio", "testo": """Nella pila LEO c'è la carta del tuo equipaggio, [b]Astronauti NASA[/b]. Toccala per leggerla. Contiene:
– un [b]motore chimico[/b] (spinta e consumo nel triangolo): basta per piccoli salti ma consuma moltissimo;
– le [b]piattaforme ISRU[/b]: l'equipaggio può prospettare da solo, ma solo siti molto idratati;
– il [b]privilegio[/b] della fazione: la tassa di lancio. Quando gli altri lanciano carte in orbita pagano 1 Aqua in più a te.

L'equipaggio è [b]umano[/b]: ripara i guasti, raccoglie le Glorie, difende i tuoi siti, fonda colonie. Portarlo in missione è utile, ma se il razzo esplode lo perdi per anni.

In mano hai già un [b]robonauta[/b] (Trivella nucleare) e una [b]raffineria[/b] (Stampaggio CVD), frutto della ricerca degli anni passati. Ti manca il propulsore.""", "attesa": ""},

{"titolo": "La tua prima asta", "testo": """In cima al mazzo dei propulsori c'è l'[b]Ugello a spina monoatomico[/b] (Monatomic Plug Nozzle): spinta 4, consumo 3, massa 0. Un ottimo motore per cominciare.

[b]Tocca la carta[/b] nella colonna a sinistra (prima riga, prima carta) e scegli [b]Asta[/b]. Offri [b]0 Aqua[/b]: chi apre l'asta vince le parità, quindi se nessuno rilancia la carta è tua gratis.

[b]Perché un'asta?[/b] È l'unico modo per avere nuovi brevetti. Le aste sono il cuore dell'economia: se un altro rilancia, paga [b]a te[/b] che hai aperto. Attento al [b]limite accademico[/b]: con 4 o più carte in mano non puoi né aprire né offrire.""", "attesa": "op_asta"},

{"titolo": "Asta vinta, supporto in omaggio", "testo": """Gli avversari hanno passato: l'Ugello è tuo per 0 Aqua.

Guarda la mano: è arrivata anche una seconda carta, il reattore [b]Fissione NERVA a cermet[/b]. Il propulsore richiede un reattore (lo vedi nella striscia dei requisiti in alto sulla carta): quando vinci un'asta ricevi [b]in omaggio[/b] la prima carta di ogni mazzo di supporto richiesto.

L'asta era la tua [b]operazione[/b] di quest'anno (una sola per turno). Premi [b]Fine turno[/b]: gli altri giocano, poi avanza il ciclo solare.""", "attesa": "fine_turno"},

{"titolo": "Il lancio in orbita", "testo": """È passato un anno: guarda in alto il [b]ciclo delle macchie solari[/b]. Siamo nella stagione [b]blu[/b] (Sole calmo): si può sorvolare Venere per guadagnare accensioni gratis. Le stagioni cambiano gli eventi e i rischi.

Ora porta in orbita le carte: apri [b]Operazione[/b] e scegli [b]Lancia tutta la mano in LEO[/b]. Il lancio costa la [b]massa[/b] delle carte in Aqua (0 + 1 + 1 + 3 = 5).

[b]Perché lanciare tutto insieme?[/b] Il lancio è un'operazione: lanciando una carta alla volta perderesti un anno per carta.""", "attesa": "op_lancio"},

{"titolo": "Assembla il razzo", "testo": """Le carte sono nella pila LEO. Ora costruisci il razzo con un'[b]azione gratuita[/b]: apri [b]Azioni gratuite[/b] e scegli [b]Sposta tutte le carte: pila LEO → razzo[/b].

Così nasce la pila razzo, con propulsore, reattore, robonauta, raffineria ed equipaggio.

[b]Perché portare anche l'equipaggio?[/b] Su Marte non c'è nessuno, ma con un umano a bordo potrai caricare la [b]Gloria[/b] di Marte (i primi umani in una zona!) e difendere il sito. In più l'evento «Guasto» non colpisce le pile con umani.""", "attesa": "trasferisci"},

{"titolo": "Fai il pieno", "testo": """Il razzo è vuoto. In LEO l'acqua si compra con l'Aqua: apri [b]Azioni gratuite[/b], scegli [b]Carica serbatoi come carburante nel razzo (da pila LEO)[/b] e metti [b]5[/b].

[b]Perché proprio 5?[/b] Guarda la plancia: massa secca 6, bagnata 12 con 5 serbatoi, cioè 11 passi di carburante. Il viaggio verso Marte costa 3 accensioni da 3 passi = 9 passi. Più acqua significherebbe più massa, quindi meno spinta e più consumo: è l'equazione del razzo. Il programma calcola tutto, ma conviene capire il principio: [b]porta solo il carburante che serve, più un piccolo margine[/b].""", "attesa": "trasferisci"},

{"titolo": "Spinta netta", "testo": """Prima di partire guarda la [b]classe di peso[/b] nella plancia: con massa bagnata 12 il razzo è un [b]trasporto[/b] (−1 alla spinta).

La spinta netta si calcola così: spinta base dell'Ugello 4, −1 per la classe trasporto, [b]+3[/b] grazie al reattore NERVA che lo alimenta (alcuni supporti migliorano il propulsore: è scritto sulla carta). Totale [b]6 accensioni[/b] per turno, consumo 3 passi ciascuna. Con la postcombustione (1 passo in più) arriverebbe a 7.

Esiste un'altra regola fondamentale: per [b]atterrare[/b] su un sito a motore serve una spinta netta maggiore della dimensione del sito. Marte ha dimensione 10: con 6 è impossibile! Ma al polo nord si arriva con una [b]linea di aerofrenata[/b]: si frena nell'atmosfera gratis, al prezzo di un tiro di pericolo.""", "attesa": ""},

{"titolo": "Verso Marte!", "testo": """Premi [b]Pilota il razzo[/b] e scegli l'[b]Ugello a spina monoatomico senza postcombustione[/b]. Sulla mappa si accendono tutte le destinazioni raggiungibili in questo turno (in oro i siti).

Tocca il [b]polo nord di Marte[/b] (la mappa si è spostata su Marte e il sito è cerchiato in giallo): vedrai il percorso, le accensioni (3), il carburante e i [b]pericoli[/b] (l'aerofrenata). Lascia attivo il [b]FINAO[/b] («il fallimento non è un'opzione»): paghi 4 Aqua per ogni pericolo e non tiri il dado. Con un dado, un 1 distruggerebbe il razzo con l'equipaggio.

Premi [b]Vola![/b]""", "attesa": "muovi", "evidenzia": "marte"},

{"titolo": "Su Marte", "testo": """Il razzo è atterrato al polo nord di Marte in un solo anno, sorvolando Venere (accensioni gratis nella stagione blu) e frenando nell'atmosfera marziana. Il FINAO ti è costato 8 Aqua: guarda il diario per tutti i dettagli del volo.

L'operazione di quest'anno l'hai già usata per il lancio, quindi la prospezione dovrà aspettare l'anno prossimo. In generale l'operazione si può fare prima o dopo il movimento: pianificare l'ordine fa risparmiare anni.

Premi [b]Fine turno[/b].""", "attesa": "fine_turno"},

{"titolo": "Prospezione", "testo": """Apri [b]Operazione[/b] e scegli la [b]Prospezione[/b] con la Trivella nucleare.

[b]Come funziona[/b]: il robonauta deve avere ISRU minore o uguale all'idratazione del sito (la Trivella ha ISRU 3, il polo nord di Marte idratazione 4: va bene). Poi si tira un dado: se è minore o uguale alla dimensione del sito il claim è tuo; con dimensione 6 o più il successo è automatico. Marte ha dimensione 10: nessun rischio.

[b]Perché Marte per primo?[/b] È vicino, grande (prospezione sicura), molto idratato (rifornimenti abbondanti) e raggiungibile con l'aerofrenata.""", "attesa": "op_prospezione"},

{"titolo": "Il claim è tuo", "testo": """Il disco del claim è sulla mappa: vale già 1 punto vittoria. Hai anche la possibilità di caricare la [b]Gloria di Marte[/b] con l'equipaggio (Azioni gratuite): riportandola in LEO otterrai la parata trionfale e 2 PV.

Premi [b]Fine turno[/b]: l'anno prossimo costruirai la fabbrica.""", "attesa": "fine_turno"},

{"titolo": "La prima fabbrica", "testo": """Apri [b]Operazione[/b] e scegli [b]Industrializzazione[/b]. Robonauta e raffineria vengono smontati (tornano nella tua mano) per costruire la [b]fabbrica[/b] sul sito.

La fabbrica vale 1 PV come gettone più il bonus di sfruttamento a fine partita (8 PV se resta l'unica del suo tipo spettrale!). E soprattutto:
– ti rifornisce di [b]7 serbatoi[/b] per operazione;
– produce le carte [b]lato nero[/b] di tipo C (carbonio), più leggere e potenti, senza costi di lancio;
– con l'equipaggio presente puoi fondare una [b]colonia[/b] permanente.""", "attesa": "op_industria"},

{"titolo": "E adesso?", "testo": """Complimenti: in pochi anni hai un claim e una fabbrica su Marte. Da qui in avanti la partita è tua (e gli avversari si svegliano).

[b]Idee per continuare[/b]:
– carica la [b]Gloria di Marte[/b] e riportala in LEO per la parata (2 PV), oppure fonda una [b]colonia[/b] con l'equipaggio;
– produci nella fabbrica le carte lato nero e consegnale in LEO: vendute valgono fino a 10 Aqua;
– compra all'asta un propulsore migliore e punta ai siti del sistema solare esterno, dove le Glorie valgono di più;
– tieni d'occhio il ciclo solare: la stagione rossa rende pericolose le fasce di radiazione.

Il pulsante [b]Consigli[/b] in alto ti suggerisce le mosse in base alla situazione; il [b]Regolamento[/b] spiega ogni regola. Buona esplorazione!""", "attesa": ""},
]
