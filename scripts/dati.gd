class_name Dati
extends RefCounted
## Dati fissi del gioco: mappa (grafo del sistema solare), carte brevetto, equipaggi, striscia del carburante,
## ciclo solare e tabelle. Caricati una sola volta (variabili statiche).

const ZONE := ["Mercurio", "Venere", "Terra", "Marte", "Cerere", "Giove", "Saturno", "Urano", "Nettuno"]
## modificatore della zona eliocentrica (spinta solare e brillamenti); Nettuno: niente energia solare (-6 con Powersat)
const MOD_ZONA := [2, 1, 0, -1, -2, -3, -4, -5, -6]
## valore alto del segnalino Gloria per zona (lato basso = 1)
const GLORIA_ALTA := [3, 2, 2, 2, 2, 3, 4, 5, 6]
const MAZZI := ["thruster", "robonaut", "refinery", "generator", "reactor", "radiator"]
const NOME_MAZZO := {"thruster": "Propulsori", "robonaut": "Robonauti", "refinery": "Raffinerie",
	"generator": "Generatori", "reactor": "Reattori", "radiator": "Radiatori"}
const NOME_MAZZO1 := {"thruster": "Propulsore", "robonaut": "Robonauta", "refinery": "Raffineria",
	"generator": "Generatore", "reactor": "Reattore", "radiator": "Radiatore"}
const SPETTRI := ["C", "S", "M", "V", "D", "H"]
const NOME_SPETTRO := {"C": "Carbonio", "S": "Pietra", "M": "Metallo", "V": "Vestoide", "D": "Oscuro", "H": "Elio-3"}
## colori dei giocatori (dal colore della carta equipaggio)
const COLORI := {"verde": Color(0.36, 0.72, 0.34), "bianco": Color(0.93, 0.93, 0.95), "viola": Color(0.66, 0.38, 0.86),
	"rosso": Color(0.9, 0.24, 0.22), "giallo": Color(0.98, 0.82, 0.22), "grigio": Color(0.55, 0.57, 0.6)}
const NOME_COLORE := {"verde": "Verde", "bianco": "Bianco", "viola": "Viola", "rosso": "Rosso", "giallo": "Giallo", "grigio": "Grigio"}
## ciclo solare: 12 caselle; stagione di ciascuna; eventi entrando nelle caselle indicate; anzianità passando da 11 a 0
const STAGIONE := ["blu", "blu", "giallo", "giallo", "giallo", "giallo", "rosso", "rosso", "rosso", "rosso", "blu", "blu"]
const CASELLE_EVENTO := [1, 2, 4, 6, 8, 10]
const NOME_STAGIONE := {"blu": "blu (anarchia)", "giallo": "gialla (tagli al bilancio)", "rosso": "rossa (brillamenti)"}
## prezzo di fabbrica (borsa) per numero di fabbriche del tipo: 0 = 10, 1 = 8, 2 = 5, 3+ = 4
const PREZZO := [10, 8, 5, 4]

const PRIVILEGI := {
	"powersat": "Powersat: +1 di spinta (spinta a raggio) a ogni astronave spingibile.",
	"finao3": "FINAO costa solo 3 Aqua.",
	"tassa_lancio": "Tasse di lancio: +1 Aqua dalla riserva ogni volta che un giocatore fa un'operazione di lancio.",
	"dharma": "Rifornimento Dharma: resa doppia dei rifornimenti al sito se il tuo equipaggio porta una Gloria.",
	"felonious": "Fuorilegge: puoi commettere reati (salto del claim, dirottamento di fabbrica, omicidio/suicidio).",
	"tasse": "Tasse: +1 Aqua dalla riserva per ogni claim o fabbrica fondati da chiunque.",
	"skunkworks": "Skunkworks: nessun limite accademico alla mano per le aste.",
	"mooncable": "Mooncable: una volta per turno, rifornimento gratuito di sporcizia in LEO (1 serbatoio all'equipaggio, 7 agli altri propulsori a sporcizia).",
	"segretario": "Segretario generale: inizi con 2 Aqua in più.",
	"blink": "Blink Telescope: un nuovo tiro per operazione di prospezione con un raygun.",
	"marketeer": "Marketeer: vinci sempre le aste in parità.",
	"scrum": "Scrum Troubleshooters: ripari un guasto ovunque, anche senza umani.",
}

static var caricati := false
static var nodi: Array = []
static var archi: Array = []
static var adiacenti: Array = []   ## per nodo: [{m, la, lb, p, e}]
static var buggy: Array = []
static var leo := 0
static var siti: Array = []       ## id dei nodi sito
static var carte: Dictionary = {}
static var equipaggi: Dictionary = {}
static var punti_striscia: Array = []   ## masse dei punti della linea nera, in ordine crescente (fino a 23)
static var vicini_buggy: Dictionary = {}

static func carica() -> void:
	if caricati:
		return
	caricati = true
	var m = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/mappa.json"))
	nodi = m["nodi"]
	archi = m["archi"]
	buggy = m.get("buggy", [])
	leo = int(m["leo"])
	adiacenti = []
	for i in nodi.size():
		adiacenti.append([])
	for ei in archi.size():
		var e = archi[ei]
		var a := int(e["a"])
		var b := int(e["b"])
		adiacenti[a].append({"m": b, "la": e["la"], "lb": e["lb"], "e": ei, "inv": false})
		adiacenti[b].append({"m": a, "la": e["lb"], "lb": e["la"], "e": ei, "inv": true})
	siti = []
	for n in nodi:
		if n.has("sito"):
			siti.append(int(n["id"]))
	for coppia in buggy:
		var a := int(coppia[0])
		var b := int(coppia[1])
		if not vicini_buggy.has(a):
			vicini_buggy[a] = []
		if not vicini_buggy.has(b):
			vicini_buggy[b] = []
		vicini_buggy[a].append(b)
		vicini_buggy[b].append(a)
	var c = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/carte.json"))
	carte = c["carte"]
	equipaggi = c["equipaggi"]
	_costruisci_striscia()

## Linea nera della striscia: tra 1 e 2 nove passi, poi 6, 4, 3, 3, quindi 2 fino a 11 e 1 da 11 a 23.
## Oltre 23 (solo massa bagnata) ogni passo scende di 2 (32-30-28-26-24-23 e 31-29-27-25-23).
static func _costruisci_striscia() -> void:
	punti_striscia = [1.0]
	var passi := {2: 9, 3: 6, 4: 4, 5: 3, 6: 3, 7: 2, 8: 2, 9: 2, 10: 2, 11: 2}
	for n in range(2, 24):
		var k: int = passi.get(n, 1)
		for j in range(1, k + 1):
			punti_striscia.append(float(n - 1) + float(j) / float(k))

## indice (numero di passi dalla massa 1) di una posizione della striscia
static func indice_striscia(massa: float) -> int:
	if massa > 23.0001:
		return punti_striscia.size() - 1 + int(ceil((massa - 23.0) / 2.0 - 0.0001))
	var best := 0
	for i in punti_striscia.size():
		if punti_striscia[i] <= massa + 0.0001:
			best = i
	return best

## posizione (massa) che si trova all'indice dato
static func massa_indice(i: int, pari_sopra := true) -> float:
	var ultimo := punti_striscia.size() - 1
	if i <= ultimo:
		return punti_striscia[max(i, 0)]
	return 23.0 + 2.0 * float(i - ultimo) - (0.0 if pari_sopra else 1.0)

## passi di carburante tra massa bagnata e secca
static func passi_carburante(bagnata: float, secca: int) -> int:
	return indice_striscia(bagnata) - indice_striscia(float(max(secca, 1)))

## scende di n passi lungo la linea nera
static func scendi(bagnata: float, n: int) -> float:
	if n <= 0:
		return bagnata
	if bagnata > 23.0001:
		var pari := int(round(bagnata)) % 2 == 0
		var b := bagnata
		while n > 0 and b > 23.0001:
			b -= 2.0
			n -= 1
			if b < 23.0:
				b = 23.0
		if n == 0:
			return b
		bagnata = b
	var i := indice_striscia(bagnata)
	return punti_striscia[max(i - n, 0)]

## aggiunge (o toglie, delta negativo) massa lungo le linee rosse: +delta e poi si scende al punto più vicino
static func aggiungi_massa(bagnata: float, delta: int) -> float:
	var v := bagnata + float(delta)
	if v > 23.0001:
		return min(round(v), 32.0) if v <= 32.0 else v
	if v < 1.0:
		return 1.0
	var best := 1.0
	for p in punti_striscia:
		if p <= v + 0.0001:
			best = p
	return best

## classe di peso dalla massa bagnata e modificatore di spinta
static func classe_peso(bagnata: float) -> Array:
	if bagnata < 1.99:
		return ["piuma", 2]
	if bagnata <= 4.34:
		return ["sonda", 1]
	if bagnata <= 8.01:
		return ["esploratore", 0]
	if bagnata <= 16.01:
		return ["trasporto", -1]
	return ["rimorchiatore", -2]

static func testo_massa(m: float) -> String:
	var intero := int(floor(m + 0.0001))
	var fr := m - float(intero)
	if fr < 0.01:
		return str(intero)
	for den in [2, 3, 4, 6, 9]:
		var num := int(round(fr * den))
		if abs(fr - float(num) / float(den)) < 0.01:
			return "%d %d/%d" % [intero, num, den]
	return "%.2f" % m

static func frazione(s) -> float:
	var t := str(s)
	if "/" in t:
		var p := t.split("/")
		return float(p[0]) / float(p[1])
	return float(t)

static func nodo(i: int) -> Dictionary:
	return nodi[i]

static func sito(i: int):
	return nodi[i].get("sito", null)

static func nome_nodo(i: int) -> String:
	var n: Dictionary = nodi[i]
	if n.has("sito"):
		return n["sito"]["it"]
	if n.has("nome"):
		return n["nome"]
	var t: String = {"hohmann": "incrocio di Hohmann", "lagrange": "punto di Lagrange", "burn": "spazio di accensione",
		"radhaz": "fascia di radiazione", "venus": "flyby di Venere"}.get(n["t"], "spazio")
	if n.get("ld", 0) == 1:
		t = "accensione di atterraggio"
	elif n.get("ld", 0) == 0.5:
		t = "mezza accensione di atterraggio"
	if n.get("hz", "") == "aero":
		t = "aerofrenata"
	elif n.get("hz", "") == "crash":
		t += " (pericolo di schianto)"
	if n.has("fb"):
		t = "flyby +%s" % (str(n["fb"]) if str(n["fb"]) != "T" else "spinta")
	return t + " (" + ZONE[int(n["z"])] + ")"

## carta: dati del lato (w bianco, b nero; per gli equipaggi a/b)
static func lato(c: Dictionary) -> Dictionary:
	var id: String = c["c"]
	if id.begins_with("EQ"):
		return equipaggi[id][c.get("l", "a")]
	return carte[id][c.get("l", "w")]

static func mazzo_di(id: String) -> String:
	if id.begins_with("EQ"):
		return "crew"
	return carte[id]["mazzo"]

static func nome_carta(c: Dictionary) -> String:
	return Testi.nome_carta(lato(c)["nome"])

static func immagine(c: Dictionary) -> String:
	return "res://assets/img/carte/%s_%s.webp" % [c["c"], c.get("l", "w")]

## massa della carta (radiatori: secondo l'orientamento)
static func massa(c: Dictionary) -> int:
	var d := lato(c)
	if d.has("pesante"):
		return int(d["pesante"][1]) if c.get("o", "l") == "h" else int(d["leggero"][1])
	return int(d.get("massa", 0))

static func radhard(c: Dictionary) -> int:
	var d := lato(c)
	if d.has("pesante"):
		return int(d["pesante"][2]) if c.get("o", "l") == "h" else int(d["leggero"][2])
	return int(d.get("rh", 0))

static func therm_forniti(c: Dictionary) -> int:
	var d := lato(c)
	if d.has("pesante"):
		return int(d["pesante"][0]) if c.get("o", "l") == "h" else int(d["leggero"][0])
	return 0
