class_name Regole
extends RefCounted
## Motore delle regole di High Frontier 4 All (gioco base).
## Lo stato è un Dictionary serializzabile in JSON: lo stesso motore gira sull'host e (in sola lettura) sui client.
## Le azioni sono Dictionary {"t": tipo, ...}; applica() le controlla, le esegue e scrive il diario.

const PILE := ["leo", "razzo", "av1", "av2"]
const NOME_PILA := {"leo": "pila LEO", "razzo": "razzo", "av1": "avamposto 1", "av2": "avamposto 2"}
const MAX_CLAIM := 9
const MAX_CUBI := 7
const MAX_CUPOLE := 7

var s: Dictionary = {}
var eventi: Array = []   ## eventi dell'ultima azione, per animazioni e suoni: {k:..., ...}

func _init(stato: Dictionary = {}) -> void:
	Dati.carica()
	s = stato

# ================================================================ creazione
## conf: {giocatori: [{nome, ia, eq (id carta), lato}], seme, eroismi}
static func nuova_partita(conf: Dictionary) -> Dictionary:
	Dati.carica()
	var st := {"v": 1, "seme": int(conf.get("seme", randi())), "n_rng": 0, "anno": 1, "sole": 0, "dischi": int(conf.get("cicli", 4)),
		"corrente": 0, "primo": 0, "fase": "turno", "anarchia": false, "uid": 0, "log": [], "turno": {},
		"siti": {}, "giocatori": [], "mazzi": {}, "glorie": [], "eroi": [], "asta": {}, "scelta": {}, "fine": false,
		"opzioni": conf.get("opzioni", {})}
	var r := Regole.new(st)
	# mazzi mescolati
	for m in Dati.MAZZI:
		var l := []
		for id in Dati.carte:
			if Dati.carte[id]["mazzo"] == m:
				l.append(id)
		l.sort()
		r._mescola(l)
		st["mazzi"][m] = l
	# equipaggi
	var eq_liberi := Dati.equipaggi.keys()
	eq_liberi.sort()
	r._mescola(eq_liberi)
	var gconf: Array = conf["giocatori"]
	for g in gconf:
		if g.get("eq", "") != "" and g["eq"] in eq_liberi:
			eq_liberi.erase(g["eq"])
	for i in gconf.size():
		var g: Dictionary = gconf[i]
		var eq: String = g.get("eq", "")
		if eq == "":
			eq = eq_liberi.pop_back()
		var lato: String = g.get("lato", "")
		if lato == "":
			lato = "a" if r._d6() <= 3 else "b"
		var dati_eq: Dictionary = Dati.equipaggi[eq][lato]
		var p := {"nome": g.get("nome", "Giocatore %d" % (i + 1)), "ia": bool(g.get("ia", false)), "eq": eq, "lato": lato,
			"colore": Dati.equipaggi[eq]["colore"], "aqua": 6, "mano": [], "pile": {}, "glorie": [], "eroi": [],
			"privilegio": dati_eq["privilegio"], "uid_remoto": g.get("uid", ""), "livello": int(g.get("livello", 2))}
		if p["privilegio"] == "segretario":
			p["aqua"] += 2
		var crew := {"c": eq, "l": lato, "u": r._nuovo_uid(), "crew": true, "p": i, "g": -1}
		p["pile"]["leo"] = {"pos": Dati.leo, "carte": [crew], "ft": 0, "glitch": false}
		st["giocatori"].append(p)
	# primo giocatore: miglior clout (A è il migliore)
	var best := 0
	for i in st["giocatori"].size():
		if r._clout(i) < r._clout(best):
			best = i
	st["primo"] = best
	st["corrente"] = best
	# glorie ed eroismi
	for z in 9:
		st["glorie"].append({"stato": "mappa", "p": -1})
	if st["giocatori"].size() >= 3 and conf.get("eroismi", true):
		for k in ["evento", "vite", "aiuto", "novellino"]:
			st["eroi"].append({"k": k, "p": -1})
	r._nuovo_turno()
	r.diario("Inizia la partita. Primo giocatore (segretario generale di Sol): %s." % st["giocatori"][best]["nome"])
	return st

func _clout(i: int) -> int:
	var p: Dictionary = s["giocatori"][i]
	return "ABCDEFGHIJKLM".find(Dati.equipaggi[p["eq"]][p["lato"]]["clout"])

# ================================================================ dadi (deterministici)
func _rng() -> float:
	var g := RandomNumberGenerator.new()
	if not s.has("rng_stato"):
		g.seed = int(s["seme"])
	else:
		g.seed = int(s["seme"])
		g.state = str(s["rng_stato"]).to_int()
	var v := g.randf()
	s["rng_stato"] = str(g.state)
	s["n_rng"] = int(s["n_rng"]) + 1
	return v

func _d6() -> int:
	return int(_rng() * 6.0) + 1

func _mescola(l: Array) -> void:
	for i in range(l.size() - 1, 0, -1):
		var j := int(_rng() * float(i + 1))
		var t = l[i]
		l[i] = l[j]
		l[j] = t

func _nuovo_uid() -> int:
	s["uid"] = int(s["uid"]) + 1
	return int(s["uid"])

func diario(t: String) -> void:
	s["log"].append({"a": s["anno"], "t": t})
	if s["log"].size() > 400:
		s["log"] = s["log"].slice(s["log"].size() - 400)

# ================================================================ accesso allo stato
func g(i: int) -> Dictionary:
	return s["giocatori"][i]

func pila(i: int, k: String):
	return g(i)["pile"].get(k, null)

func stagione() -> String:
	return Dati.STAGIONE[int(s["sole"])]

func sito_stato(n: int) -> Dictionary:
	var k := str(n)
	if not s["siti"].has(k):
		s["siti"][k] = {"claim": -1, "fab": false, "col": false, "bust": false, "umani": false}
	return s["siti"][k]

func sito_info(n: int) -> Dictionary:
	return s["siti"].get(str(n), {"claim": -1, "fab": false, "col": false, "bust": false, "umani": false})

func num_fabbriche(spettro: String) -> int:
	var n := 0
	for k in s["siti"]:
		var v: Dictionary = s["siti"][k]
		if v["fab"] and Dati.nodi[int(k)]["sito"]["sp"] == spettro:
			n += 1
	return n

func prezzo(spettro: String) -> int:
	return Dati.PREZZO[min(num_fabbriche(spettro), 3)]

func privilegio(i: int) -> String:
	if s["anarchia"]:
		return "felonious"
	return g(i)["privilegio"]

static func ha_powersat(stato: Dictionary, i: int) -> bool:
	var p: Dictionary = stato["giocatori"][i]
	if p["privilegio"] == "powersat" and not stato.get("anarchia", false):
		return true
	if p.get("powersat", false):
		return true
	for k in stato["siti"]:
		var v: Dictionary = stato["siti"][k]
		if v["fab"] and v["claim"] == i and Dati.nodi[int(k)]["sito"].get("push", false):
			return true
	# chi ha il Powersat (ESA) lo concede agli avversari? Solo per accordo: non automatico
	return false

func powersat(i: int) -> bool:
	return Regole.ha_powersat(s, i)

func secca(pl: Dictionary) -> int:
	var m := int(pl.get("ft", 0))
	for c in pl["carte"]:
		m += Dati.massa(c)
	return max(m, 1)

func zona(n: int) -> int:
	return int(Dati.nodi[n]["z"])

func carburante(i: int) -> int:
	var r = pila(i, "razzo")
	if r == null:
		return 0
	return Dati.passi_carburante(float(r["bagnata"]), secca(r))

## umani (equipaggio) nella pila
func umani(pl: Dictionary) -> bool:
	for c in pl["carte"]:
		if c.get("crew", false):
			return true
	return false

## umani di un giocatore in uno spazio (LEO contiene sempre umani)
func umani_in(i: int, n: int) -> bool:
	if n == Dati.leo:
		return true
	for k in PILE:
		var pl = pila(i, k)
		if pl != null and int(pl["pos"]) == n and umani(pl):
			return true
	return false

func avversari_umani_in(i: int, n: int) -> bool:
	if n == Dati.leo:
		return false
	for j in s["giocatori"].size():
		if j != i and umani_in(j, n):
			return true
	return false

func puo_reato(i: int, n: int) -> bool:
	return privilegio(i) == "felonious" and umani_in(i, n) and not avversari_umani_in(i, n)

func pile_in(i: int, n: int) -> Array:
	var out := []
	for k in PILE:
		var pl = pila(i, k)
		if pl != null and int(pl["pos"]) == n:
			out.append(k)
	return out

func trova_carta(i: int, uid: int) -> Array:
	for k in PILE:
		var pl = pila(i, k)
		if pl == null:
			continue
		for j in pl["carte"].size():
			if int(pl["carte"][j]["u"]) == uid:
				return [k, j]
	return []

# ================================================================ turno
func _nuovo_turno() -> void:
	s["turno"] = {"mosso": false, "op": false, "mossi": [], "omicidio": false, "martian": false, "mooncable": false, "sporco_crew": false, "scartati": 0}

func corrente() -> int:
	return int(s["corrente"])

func turno_di(i: int) -> bool:
	return s["fase"] == "turno" and corrente() == i and not s["fine"]

func fine_turno() -> void:
	# limite di avamposti: al massimo due (garantito dai due posti)
	var p := corrente()
	_deposita_glorie(p)
	var n: int = s["giocatori"].size()
	var prossimo: int = (p + 1) % n
	if prossimo == int(s["primo"]):
		_fine_anno()
		if s["fine"]:
			return
	s["corrente"] = prossimo
	_nuovo_turno()
	eventi.append({"k": "turno", "p": prossimo})

func _fine_anno() -> void:
	var vecchia := stagione()
	s["sole"] = (int(s["sole"]) + 1) % 12
	var nuova := stagione()
	s["anno"] = int(s["anno"]) + 1
	if vecchia == "giallo" and nuova != "giallo":
		_kreutz()
	if vecchia == "blu" and nuova != "blu" and s["anarchia"]:
		s["anarchia"] = false
		diario("Finisce la stagione blu: finisce l'anarchia, tornano i privilegi delle fazioni.")
	if int(s["sole"]) in Dati.CASELLE_EVENTO:
		_evento()
	if int(s["sole"]) == 0:
		s["dischi"] = int(s["dischi"]) - 1
		diario("Superata la soglia di anzianità: si toglie un disco (ne restano %d)." % s["dischi"])
		eventi.append({"k": "anzianita", "resto": s["dischi"]})
		if int(s["dischi"]) <= 0:
			s["fine"] = true
			s["fase"] = "fine"
			diario("Fine della partita dopo %d anni." % (int(s["anno"]) - 1))
			eventi.append({"k": "fine"})

func _kreutz() -> void:
	for n in Dati.siti:
		if Dati.nodi[n]["sito"]["en"] == "Kreutz Sungrazer":
			for i in s["giocatori"].size():
				for k in pile_in(i, n):
					_distruggi_pila(i, k, "la cometa di Kreutz si avvicina troppo al Sole")
			var st := sito_info(n)
			if st["fab"]:
				sito_stato(n)["fab"] = false
				sito_stato(n)["claim"] = -1
				diario("La fabbrica sulla cometa radente di Kreutz è distrutta.")

# ================================================================ eventi del ciclo solare
func _evento() -> void:
	var d := _d6()
	var st := stagione()
	eventi.append({"k": "evento", "dado": d, "stagione": st})
	if d <= 2:
		diario("Evento (dado %d): ispirazione. La prima carta di ogni mazzo va in fondo." % d)
		for m in Dati.MAZZI:
			var l: Array = s["mazzi"][m]
			if l.size() > 1:
				l.append(l.pop_front())
	elif d == 3:
		diario("Evento (dado 3): guasto. Ogni giocatore mette un guasto sulla pila con più carte senza guasti né umani.")
		for i in s["giocatori"].size():
			var best := ""
			var bn := 0
			for k in PILE:
				var pl = pila(i, k)
				if pl == null or pl["glitch"] or k == "leo":
					continue
				if umani(pl) or umani_in(i, int(pl["pos"])):
					continue
				if pl["carte"].size() > bn:
					bn = pl["carte"].size()
					best = k
			if best != "":
				pila(i, best)["glitch"] = true
				diario("  %s: guasto su %s." % [g(i)["nome"], NOME_PILA[best]])
	elif d == 4:
		diario("Evento (dado 4): esplosione sulla rampa / detriti spaziali in LEO.")
		for i in s["giocatori"].size():
			var bk := ""
			var bj := -1
			var bm := -1
			for k in PILE:
				var pl = pila(i, k)
				if pl == null or int(pl["pos"]) != Dati.leo:
					continue
				for j in pl["carte"].size():
					var c: Dictionary = pl["carte"][j]
					if c.get("crew", false) or c.get("l", "w") == "b":
						continue
					var m := Dati.massa(c)
					if m > bm:
						bm = m
						bk = k
						bj = j
			if bj >= 0:
				var c: Dictionary = pila(i, bk)["carte"][bj]
				diario("  %s perde %s." % [g(i)["nome"], Dati.nome_carta(c)])
				_dismetti(i, bk, bj, "esplosione")
	else:
		if st == "blu":
			s["anarchia"] = true
			diario("Evento (dado %d) in stagione blu: anarchia! Fino alla fine della stagione blu tutti perdono il privilegio di fazione e diventano fuorilegge." % d)
		elif st == "giallo":
			diario("Evento (dado %d) in stagione gialla: tagli al bilancio. Ogni giocatore scarta una carta dalla mano." % d)
			for i in s["giocatori"].size():
				var p := g(i)
				if p["mano"].is_empty():
					continue
				var id := _carta_meno_utile(i)
				p["mano"].erase(id)
				s["mazzi"][Dati.carte[id]["mazzo"]].append(id)
				diario("  %s scarta %s." % [p["nome"], Testi.nome_carta(Dati.carte[id]["w"]["nome"])])
		else:
			var sev := _d6()
			diario("Evento (dado %d) in stagione rossa: brillamento solare! Gravità %d (più il modificatore della zona)." % [d, sev])
			eventi.append({"k": "brillamento", "gravita": sev})
			_brillamento(sev)

func _carta_meno_utile(i: int) -> String:
	var p := g(i)
	var best: String = p["mano"][0]
	var bv := 999
	for id in p["mano"]:
		var v := IA.valore_carta(self, i, id)
		if v < bv:
			bv = v
			best = id
	return best

func _brillamento(sev: int) -> void:
	for i in s["giocatori"].size():
		for k in PILE:
			var pl = pila(i, k)
			if pl == null:
				continue
			var n: int = int(pl["pos"])
			var nd: Dictionary = Dati.nodi[n]
			if n == Dati.leo or nd.has("sito") or n == 73:
				continue
			if nd["t"] == "radhaz" and not nd.get("sol", false):
				continue
			var forza := sev + int(Dati.MOD_ZONA[int(nd["z"])])
			var j: int = pl["carte"].size() - 1
			while j >= 0:
				var c: Dictionary = pl["carte"][j]
				var rh := Dati.radhard(c)
				if not c.get("crew", false) and not Dati.lato(c).get("vela", false) and rh < forza:
					diario("  Il brillamento distrugge %s di %s (resistenza %d < %d)." % [Dati.nome_carta(c), g(i)["nome"], rh, forza])
					_dismetti(i, k, j, "brillamento")
				j -= 1

# ================================================================ dismissioni
## dismette la carta j della pila k: torna in mano (equipaggio: in LEO). motivo: guasto/pericolo/fascia ablano i radiatori pesanti
func _dismetti(i: int, k: String, j: int, motivo := "") -> void:
	var pl = pila(i, k)
	if pl == null or j >= pl["carte"].size():
		return
	var c: Dictionary = pl["carte"][j]
	if motivo in ["guasto", "pericolo", "fascia"] and Dati.mazzo_di(c["c"]) == "radiator" and c.get("o", "l") == "h":
		var vecchia := Dati.massa(c)
		c["o"] = "l"
		diario("  Il radiatore %s si abla: passa al lato leggero." % Dati.nome_carta(c))
		if k == "razzo":
			pl["bagnata"] = Dati.aggiungi_massa(float(pl["bagnata"]), Dati.massa(c) - vecchia)
		return
	pl["carte"].remove_at(j)
	if k == "razzo" and pl.has("bagnata"):
		pl["bagnata"] = max(Dati.aggiungi_massa(float(pl["bagnata"]), -Dati.massa(c)), float(secca(pl)))
	if c.get("crew", false):
		if int(c.get("g", -1)) >= 0:
			var z: int = c["g"]
			g(i)["glorie"].append({"z": z, "v": 1})
			s["glorie"][z] = {"stato": "presa", "p": i}
			diario("  %s: la Gloria di %s resta al valore più basso (tragedia)." % [g(i)["nome"], Dati.ZONE[z]])
			c["g"] = -1
		var leo: Dictionary = pila(i, "leo")
		leo["carte"].append(c)
	else:
		g(i)["mano"].append(c["c"])
	eventi.append({"k": "dismissione", "p": i, "carta": c["c"]})
	_pulisci_pila(i, k, motivo != "")

func _pulisci_pila(i: int, k: String, involontaria := false) -> void:
	var pl = pila(i, k)
	if pl == null or k == "leo":
		return
	if pl["carte"].is_empty() and (involontaria or int(pl.get("ft", 0)) == 0):
		if int(pl.get("ft", 0)) > 0:
			diario("  I serbatoi rimasti si perdono nello spazio.")
		g(i)["pile"].erase(k)
		return
	if k == "razzo":
		var ha_spinta := false
		for c in pl["carte"]:
			if Dati.lato(c).get("spinta") is Dictionary:
				ha_spinta = true
		if not ha_spinta and involontaria:
			pl["bagnata"] = float(secca(pl))

func _distruggi_pila(i: int, k: String, perche: String) -> void:
	var pl = pila(i, k)
	if pl == null:
		return
	diario("  %s perde la %s: %s." % [g(i)["nome"], NOME_PILA[k], perche])
	while not pl["carte"].is_empty():
		_dismetti(i, k, pl["carte"].size() - 1, "distruzione")
		pl = pila(i, k)
		if pl == null:
			break
	if pila(i, k) != null:
		g(i)["pile"].erase(k)

# ================================================================ applicazione delle azioni
## ritorna "" se l'azione è valida ed è stata eseguita, altrimenti il motivo del rifiuto
func applica(a: Dictionary, chi: int) -> String:
	eventi = []
	if s["fine"]:
		return "La partita è finita."
	var t: String = a.get("t", "")
	if s["fase"] == "asta":
		if t in ["offerta", "passa"]:
			return _azione_asta(a, chi)
		return "C'è un'asta in corso."
	if s["fase"] == "scelta":
		if t == "scegli":
			return _azione_scelta(a, chi)
		return "Si attende una scelta."
	if chi != corrente():
		return "Non è il tuo turno."
	match t:
		"fine_turno":
			fine_turno()
			return ""
		"muovi":
			return _muovi(a)
		"op_reddito":
			return _op_reddito()
		"op_asta":
			return _op_asta(a)
		"op_mercato":
			return _op_mercato(a)
		"op_lancio":
			return _op_lancio(a)
		"op_rifornimento":
			return _op_rifornimento(a)
		"op_prospezione":
			return _op_prospezione(a)
		"op_industria":
			return _op_industria(a)
		"op_produzione":
			return _op_produzione(a)
		"op_consegna":
			return _op_consegna(a)
		"trasferisci":
			return _trasferisci(a)
		"serbatoi":
			return _serbatoi(a)
		"fogg":
			return _fogg(a)
		"colonia":
			return _colonia(a)
		"salto_claim":
			return _salto_claim(a)
		"gloria":
			return _carica_gloria(a)
		"scarta":
			return _scarta(a)
		"dismetti":
			return _dismetti_volontario(a)
		"ripara":
			return _ripara(a)
		"sporco":
			return _sporco(a)
		"mooncable":
			return _mooncable(a)
		"martian":
			return _martian(a)
		"orienta":
			return _orienta(a)
		"in_avamposto":
			return _in_avamposto(a)
	return "Azione sconosciuta."

## prova un'azione su una copia dello stato senza modificarlo
func applica_prova(a: Dictionary) -> bool:
	var copia := Regole.new(s.duplicate(true))
	return copia.applica(a, corrente()) == ""

func _serve_op() -> String:
	if s["turno"]["op"]:
		return "Hai già fatto l'operazione di questo turno."
	return ""

# ---------------------------------------------------------------- operazioni
func _op_reddito() -> String:
	var e := _serve_op()
	if e != "":
		return e
	var p := corrente()
	g(p)["aqua"] += 1
	s["turno"]["op"] = true
	diario("%s: reddito, +1 Aqua (ora %d)." % [g(p)["nome"], g(p)["aqua"]])
	eventi.append({"k": "aqua", "p": p})
	return ""

func limite_accademico(i: int) -> bool:
	return g(i)["mano"].size() >= 4 and privilegio(i) != "skunkworks"

func _op_asta(a: Dictionary) -> String:
	var e := _serve_op()
	if e != "":
		return e
	var p := corrente()
	var m: String = a.get("mazzo", "")
	if not m in Dati.MAZZI or s["mazzi"][m].is_empty():
		return "Mazzo non valido."
	if limite_accademico(p):
		return "Hai 4 o più carte in mano: limite accademico, non puoi aprire un'asta (scarta qualche carta)."
	var off := int(a.get("offerta", 0))
	if off < 0 or off > int(g(p)["aqua"]):
		return "Offerta non valida."
	var carta: String = s["mazzi"][m][0]
	s["turno"]["op"] = true
	s["asta"] = {"mazzo": m, "carta": carta, "iniz": p, "offerta": off, "migliore": p, "passati": [], "turno": p}
	s["fase"] = "asta"
	diario("%s apre un'asta per %s con un'offerta di %d Aqua." % [g(p)["nome"], Testi.nome_carta(Dati.carte[carta]["w"]["nome"]), off])
	eventi.append({"k": "asta", "carta": carta})
	_avanza_asta()
	return ""

func puo_offrire(i: int) -> bool:
	return not limite_accademico(i)

## minimo per rilanciare
func minimo_asta(i: int) -> int:
	var a: Dictionary = s["asta"]
	var best: int = a["offerta"]
	var mig: int = a["migliore"]
	if i == mig:
		return best
	# chi apre vince le parità; il Marketeer vince sempre le parità
	if i == int(a["iniz"]) or privilegio(i) == "marketeer":
		if privilegio(mig) == "marketeer" and mig != i:
			return best + 1
		return best
	return best + 1

func _avanza_asta() -> void:
	var a: Dictionary = s["asta"]
	var n: int = s["giocatori"].size()
	var i: int = a["turno"]
	for k in n:
		i = (i + 1) % n
		if i == int(a["migliore"]):
			continue
		if i in a["passati"]:
			continue
		if not puo_offrire(i) or g(i)["aqua"] < minimo_asta(i):
			a["passati"].append(i)
			continue
		a["turno"] = i
		return
	_chiudi_asta()

func _azione_asta(az: Dictionary, chi: int) -> String:
	var a: Dictionary = s["asta"]
	if chi != int(a["turno"]):
		return "Non tocca a te offrire."
	if az["t"] == "passa":
		a["passati"].append(chi)
		diario("  %s passa." % g(chi)["nome"])
		_avanza_asta()
		return ""
	var v := int(az.get("valore", 0))
	if v < minimo_asta(chi) or v > int(g(chi)["aqua"]):
		return "Offerta non valida (minimo %d)." % minimo_asta(chi)
	a["offerta"] = v
	a["migliore"] = chi
	diario("  %s offre %d Aqua." % [g(chi)["nome"], v])
	# chi aveva passato resta fuori; gli altri possono rilanciare
	_avanza_asta()
	return ""

func _chiudi_asta() -> void:
	var a: Dictionary = s["asta"]
	var w: int = a["migliore"]
	var v: int = a["offerta"]
	var iniz: int = a["iniz"]
	g(w)["aqua"] -= v
	if w != iniz:
		g(iniz)["aqua"] += v
	var m: String = a["mazzo"]
	var carta: String = s["mazzi"][m].pop_front()
	g(w)["mano"].append(carta)
	diario("%s vince l'asta: %s per %d Aqua%s." % [g(w)["nome"], Testi.nome_carta(Dati.carte[carta]["w"]["nome"]), v,
		"" if w == iniz else " (pagati a %s)" % g(iniz)["nome"]])
	# supporti in omaggio: uno per tipo richiesto
	var tipi := {}
	for gr in Dati.carte[carta]["w"].get("req", []):
		for sim in gr:
			if sim in ["B", "P", "X"]:
				tipi["reactor"] = true
			elif sim in ["e", "p"]:
				tipi["generator"] = true
			elif sim == "T":
				tipi["radiator"] = true
	for mz in ["reactor", "generator", "radiator"]:
		if tipi.has(mz) and not s["mazzi"][mz].is_empty():
			var sup: String = s["mazzi"][mz].pop_front()
			g(w)["mano"].append(sup)
			diario("  Supporto in omaggio: %s." % Testi.nome_carta(Dati.carte[sup]["w"]["nome"]))
	eventi.append({"k": "asta_vinta", "p": w, "carta": carta})
	s["asta"] = {}
	s["fase"] = "turno"

func _azione_scelta(_a: Dictionary, _chi: int) -> String:
	s["fase"] = "turno"
	return ""

func _op_mercato(a: Dictionary) -> String:
	var e := _serve_op()
	if e != "":
		return e
	var p := corrente()
	if a.has("id"):
		var id: String = a["id"]
		if not id in g(p)["mano"]:
			return "La carta non è nella tua mano."
		g(p)["mano"].erase(id)
		s["mazzi"][Dati.carte[id]["mazzo"]].append(id)
		g(p)["aqua"] += 3
		s["turno"]["op"] = true
		diario("%s vende %s al libero mercato: +3 Aqua." % [g(p)["nome"], Testi.nome_carta(Dati.carte[id]["w"]["nome"])])
		eventi.append({"k": "aqua", "p": p})
		return ""
	var uid := int(a.get("uid", -1))
	var dove := trova_carta(p, uid)
	if dove.is_empty() or int(pila(p, dove[0])["pos"]) != Dati.leo:
		return "La carta deve essere in LEO."
	var c: Dictionary = pila(p, dove[0])["carte"][dove[1]]
	if c.get("l", "w") != "b" or c.get("crew", false):
		return "In LEO si vendono solo carte sul lato nero (prodotte nello spazio)."
	var sp: String = Dati.carte[c["c"]]["b"]["spec"]
	var v := prezzo(sp)
	pila(p, dove[0])["carte"].remove_at(dove[1])
	s["mazzi"][Dati.carte[c["c"]]["mazzo"]].append(c["c"])
	g(p)["aqua"] += v
	s["turno"]["op"] = true
	diario("%s vende %s (lato nero, tipo %s) al libero mercato: +%d Aqua." % [g(p)["nome"], Dati.nome_carta(c), sp, v])
	_pulisci_pila(p, dove[0])
	eventi.append({"k": "aqua", "p": p})
	return ""

func _op_lancio(a: Dictionary) -> String:
	var e := _serve_op()
	if e != "":
		return e
	var p := corrente()
	var lista: Array = a.get("carte", [])
	if lista.is_empty():
		return "Scegli le carte da lanciare."
	var costo := 0
	var mano: Array = g(p)["mano"].duplicate()
	var nuove := []
	for x in lista:
		var id: String = x["id"] if x is Dictionary else str(x)
		if not id in mano:
			return "Carta non in mano."
		mano.erase(id)
		var c := {"c": id, "l": "w", "u": _nuovo_uid()}
		if Dati.carte[id]["mazzo"] == "radiator":
			c["o"] = x.get("o", "l") if x is Dictionary else "l"
		costo += Dati.massa(c)
		nuove.append(c)
	if costo > int(g(p)["aqua"]):
		return "Servono %d Aqua (massa totale)." % costo
	g(p)["aqua"] -= costo
	g(p)["mano"] = mano
	for c in nuove:
		pila(p, "leo")["carte"].append(c)
	s["turno"]["op"] = true
	var nomi := []
	for c in nuove:
		nomi.append(Dati.nome_carta(c))
	diario("%s lancia in LEO: %s (costo %d Aqua)." % [g(p)["nome"], ", ".join(nomi), costo])
	for j in s["giocatori"].size():
		if privilegio(j) == "tassa_lancio":
			g(j)["aqua"] += 1
			diario("  %s incassa la tassa di lancio: +1 Aqua." % g(j)["nome"])
	eventi.append({"k": "lancio", "p": p})
	return ""

## carte con piattaforma ISRU funzionanti in una pila: [{j, tipo, isru}]
func piattaforme(i: int, k: String) -> Array:
	var pl = pila(i, k)
	var out := []
	if pl == null:
		return out
	var z := zona(int(pl["pos"]))
	for j in pl["carte"].size():
		var c: Dictionary = pl["carte"][j]
		var d := Dati.lato(c)
		var lista := []
		if c.get("crew", false):
			lista = d["isru"]
		elif d.get("isru") != null:
			lista = [d["isru"]]
		if lista.is_empty():
			continue
		if not c.get("crew", false) and not Navigazione.operativa(pl["carte"], j, z, powersat(i)):
			continue
		for x in lista:
			for tipo in str(x[0]).split("+"):
				out.append({"j": j, "u": c["u"], "tipo": tipo, "isru": int(x[1])})
	return out

func _isru_modificato(i: int, k: String, base: int, n: int) -> int:
	var pl = pila(i, k)
	var v := base
	var s_info = Dati.sito(n)
	for c in pl["carte"]:
		var ab: String = Dati.lato(c).get("abil", "")
		if ab == "isru_meno1":
			v -= 1
		if ab == "isru_aerostati_meno2" and s_info != null and "aerostato" in str(s_info["it"]).to_lower():
			v -= 2
		if ab == "magbeam" and powersat(i):
			v = min(v, 2)
	return max(v, 0)

func idratazione(i: int, n: int) -> int:
	var si = Dati.sito(n)
	var h: int = int(si["idr"])
	# Atmospheric Scoop: aerostati adiacenti/colocati valgono 2 gocce
	if "aerostato" in str(si["it"]).to_lower():
		for k in PILE:
			var pl = pila(i, k)
			if pl == null:
				continue
			for c in pl["carte"]:
				if Dati.lato(c).get("abil", "") == "aerostati_idr2":
					var pos: int = int(pl["pos"])
					if pos == n or n in Navigazione.adiacenti_raygun(pos):
						h = max(h, 2)
	return h

func _op_rifornimento(a: Dictionary) -> String:
	var e := _serve_op()
	if e != "":
		return e
	var p := corrente()
	var k: String = a.get("pila", "razzo")
	var pl = pila(p, k)
	if pl == null:
		return "Pila inesistente."
	var n: int = int(pl["pos"])
	var tipo: String = a.get("tipo", "isru")
	var dest: String = a.get("dest", k)
	var come_carb: bool = a.get("carburante", true)
	var quanti := 0
	var grado := "blu"
	if tipo == "aria":
		return _air_eater(p, a)
	if not Dati.nodi[n].has("sito"):
		return "Bisogna essere su un sito."
	if pl["glitch"] and not _tiro_guasto(p, k):
		s["turno"]["op"] = true
		return ""
	if tipo == "isru":
		var best := -1
		for pf in piattaforme(p, k):
			var v := _isru_modificato(p, k, int(pf["isru"]), n)
			if best < 0 or v < best:
				best = v
		if best < 0:
			return "Serve una carta funzionante con piattaforma ISRU."
		quanti = 1 + idratazione(p, n) - best
		if quanti <= 0:
			return "La tua ISRU (%d) è troppo alta per l'idratazione del sito (%d)." % [best, idratazione(p, n)]
	elif tipo == "fabbrica":
		var si := sito_info(n)
		if not si["fab"]:
			return "Qui non c'è una fabbrica."
		if int(si["claim"]) != p:
			if not puo_reato(p, n):
				return "La fabbrica è di un avversario: serve il suo permesso o un reato (dirottamento)."
			diario("%s dirotta la fabbrica di %s (reato)." % [g(p)["nome"], g(int(si["claim"]))["nome"]])
		quanti = 7
	else:
		return "Tipo di rifornimento sconosciuto."
	# raddoppi
	var doppio := false
	for c in pl["carte"]:
		if Dati.lato(c).get("abil", "") == "refuel_doppio":
			doppio = true
		if c.get("crew", false) and int(c.get("g", -1)) >= 0 and privilegio(p) == "dharma":
			doppio = true
	if doppio:
		quanti *= 2
	s["turno"]["op"] = true
	_metti_ft(p, n, dest, quanti, come_carb)
	diario("%s rifornisce %s su %s: +%d serbatoi d'acqua%s." % [g(p)["nome"], "con la fabbrica" if tipo == "fabbrica" else "con l'ISRU",
		Dati.nome_nodo(n), quanti, " come carburante" if (dest == "razzo" and come_carb) else ""])
	eventi.append({"k": "rifornimento", "p": p, "n": n, "q": quanti})
	return ""

func _metti_ft(p: int, n: int, dest: String, quanti: int, come_carb: bool) -> void:
	var pl = pila(p, dest)
	if pl == null or int(pl["pos"]) != n:
		# crea un avamposto
		dest = ""
		for k in ["av1", "av2"]:
			if pila(p, k) == null:
				dest = k
				break
		if dest == "":
			diario("  Nessun posto libero per un avamposto: i serbatoi vanno nel razzo.")
			dest = "razzo"
			if pila(p, "razzo") == null or int(pila(p, "razzo")["pos"]) != n:
				return
		else:
			g(p)["pile"][dest] = {"pos": n, "carte": [], "ft": 0, "glitch": false}
		pl = pila(p, dest)
	if dest == "razzo" and come_carb:
		_aggiungi_carburante(pl, quanti, "blu")
	else:
		pl["ft"] = int(pl.get("ft", 0)) + quanti
		if dest == "razzo":
			pl["bagnata"] = Dati.aggiungi_massa(float(pl["bagnata"]), quanti)
			_limita_bagnata(p, pl)

## la scala della massa bagnata finisce a 32: il carburante che non ci sta più va perso
func _limita_bagnata(p: int, pl: Dictionary) -> void:
	var tetto: float = max(32.0, float(secca(pl)))
	if float(pl["bagnata"]) > tetto:
		pl["bagnata"] = tetto
		diario("%s: massa bagnata oltre 32, il carburante in eccesso va perso." % g(p)["nome"])

func _aggiungi_carburante(pl: Dictionary, quanti: int, grado: String) -> void:
	var b := float(pl["bagnata"])
	var vuoto := Dati.passi_carburante(b, secca(pl)) == 0
	for x in quanti:
		b = Dati.aggiungi_massa(b, 1)
	pl["bagnata"] = min(b, 32.0)
	if vuoto:
		pl["grado"] = grado
	elif grado == "grigio" or pl.get("grado", "blu") == "grigio":
		pl["grado"] = "grigio"

func _air_eater(p: int, a: Dictionary) -> String:
	var pl = pila(p, "razzo")
	if pl == null:
		return "Serve il razzo."
	var n: int = int(pl["pos"])
	if Dati.nodi[n].get("hz", "") != "aero":
		return "Il razzo deve trovarsi su un pericolo di aerofrenata."
	var ok := false
	var z := zona(n)
	for j in pl["carte"].size():
		var c: Dictionary = pl["carte"][j]
		if Dati.lato(c).get("pacman", false) and Navigazione.operativa(pl["carte"], j, z, powersat(p)):
			ok = true
	if not ok:
		return "Serve una carta funzionante con l'icona mangia-aria."
	var opz := Navigazione.opzioni_spinta(s, p, pl["carte"], n, float(pl["bagnata"]), secca(pl))
	if opz.is_empty():
		return "Serve un propulsore attivabile."
	var cons: float = float(opz[0]["consumo"])
	for o in opz:
		cons = min(cons, float(o["consumo"]))
	var q := 5 - int(ceil(cons - 0.0001))
	if q <= 0:
		return "Il consumo del propulsore è troppo alto per raccogliere atmosfera."
	s["turno"]["op"] = true
	if not _pericolo(p, "razzo", bool(a.get("finao", false)), "rifornimento in atmosfera"):
		return ""
	pl["bagnata"] = Dati.scendi(float(pl["bagnata"]), 0)
	_aggiungi_carburante(pl, q, "blu" if pl.get("grado", "blu") != "grigio" else "grigio")
	diario("%s raccoglie atmosfera: +%d serbatoi di carburante." % [g(p)["nome"], q])
	return ""

func _tiro_guasto(p: int, k: String) -> bool:
	var pl = pila(p, k)
	var d := _d6()
	diario("  Tiro di guasto per la %s di %s: %d." % [NOME_PILA[k], g(p)["nome"], d])
	eventi.append({"k": "guasto", "dado": d})
	var j: int = pl["carte"].size() - 1
	var colpita := false
	while j >= 0:
		var c: Dictionary = pl["carte"][j]
		if not c.get("crew", false) and Dati.radhard(c) == d:
			diario("    %s si guasta (resistenza %d)." % [Dati.nome_carta(c), d])
			_dismetti(p, k, j, "guasto")
			colpita = true
			pl = pila(p, k)
			if pl == null:
				return false
		j -= 1
	return true

## tiro di pericolo (o FINAO): false se la pila è distrutta
func _pericolo(p: int, k: String, finao: bool, cosa: String) -> bool:
	var costo := 3 if privilegio(p) == "finao3" else 4
	if finao and int(g(p)["aqua"]) >= costo:
		g(p)["aqua"] -= costo
		diario("  %s paga %d Aqua di FINAO per %s: nessun rischio." % [g(p)["nome"], costo, cosa])
		eventi.append({"k": "finao", "p": p})
		return true
	var d := _d6()
	eventi.append({"k": "pericolo", "dado": d})
	if d == 1:
		diario("  Tiro di pericolo per %s: 1! Disastro." % cosa)
		_distruggi_pila(p, k, "schianto")
		return false
	diario("  Tiro di pericolo per %s: %d, tutto bene." % [cosa, d])
	return true

func _op_prospezione(a: Dictionary) -> String:
	var e := _serve_op()
	if e != "":
		return e
	var p := corrente()
	var k: String = a.get("pila", "razzo")
	var pl = pila(p, k)
	if pl == null:
		return "Pila inesistente."
	var n: int = int(pl["pos"])
	var uid := int(a.get("carta", -1))
	var pf_sel = null
	for pf in piattaforme(p, k):
		if int(pf["u"]) == uid and (a.get("tipo", "") == "" or pf["tipo"] == a["tipo"]):
			pf_sel = pf
	if pf_sel == null:
		return "Scegli una carta funzionante con piattaforma ISRU."
	var bersagli: Array = a.get("siti", [n])
	var validi := siti_prospettabili(p, k, pf_sel)
	for b in bersagli:
		if not int(b) in validi:
			return "Il sito %s non è prospettabile da qui con questa carta." % Dati.nome_nodo(int(b))
	if bersagli.is_empty():
		return "Nessun sito scelto."
	# Luna: permesso del primo giocatore o reato
	for b in bersagli:
		if str(Dati.nodi[int(b)]["sito"]["it"]).begins_with("Luna") and int(s["primo"]) != p and not a.get("permesso_luna", false):
			if not puo_reato(p, int(b)):
				return "Per la Luna serve il permesso del primo giocatore (%s) o un reato." % g(int(s["primo"]))["nome"]
	if pl["glitch"] and not _tiro_guasto(p, k):
		s["turno"]["op"] = true
		return ""
	s["turno"]["op"] = true
	if trova_carta(p, int(pf_sel["u"])).is_empty():
		diario("  Il guasto ha messo fuori uso la piattaforma: niente prospezione.")
		return ""
	pl = pila(p, k)
	var tipo: String = pf_sel["tipo"]
	var tutti: Array = bersagli.duplicate()
	if tipo == "buggy":
		for b in bersagli:
			for v in Dati.vicini_buggy.get(int(b), []):
				if not v in tutti and int(v) in siti_prospettabili(p, k, pf_sel, true):
					tutti.append(v)
	var reroll_raygun := 0
	if tipo == "raygun":
		for c in pl["carte"]:
			if Dati.lato(c).get("abil", "") == "reroll_raygun":
				reroll_raygun = 1
	var blink := tipo == "raygun" and privilegio(p) == "blink"
	var falliti := []
	var primo := true
	for b in tutti:
		var ok := _tiro_dimensione(p, k, int(b), tipo, blink and primo)
		primo = false
		if not ok:
			falliti.append(b)
		else:
			_piazza_claim(p, int(b))
	if reroll_raygun > 0 and not falliti.is_empty():
		var b = falliti[0]
		diario("  La microsonda di Lorentz ritenta su %s." % Dati.nome_nodo(int(b)))
		if _tiro_dimensione(p, k, int(b), tipo, false, true):
			falliti.erase(b)
			_piazza_claim(p, int(b))
	for b in falliti:
		sito_stato(int(b))["bust"] = true
		diario("  %s è sterile (disco rosso)." % Dati.nome_nodo(int(b)))
	eventi.append({"k": "prospezione", "p": p})
	return ""

## siti prospettabili da una pila con una piattaforma
func siti_prospettabili(p: int, k: String, pf: Dictionary, ignora_portata := false) -> Array:
	var pl = pila(p, k)
	var n: int = int(pl["pos"])
	var cand := []
	if Dati.nodi[n].has("sito"):
		cand.append(n)
	if pf["tipo"] == "raygun" and not (Dati.nodi[n].has("sito") and Dati.nodi[n]["sito"]["atm"]):
		for m in Navigazione.adiacenti_raygun(n):
			if Dati.nodi[m].has("sito") and not Dati.nodi[m]["sito"]["atm"]:
				cand.append(m)
	if ignora_portata:
		cand = Dati.siti
	var out := []
	for m in cand:
		var st := sito_info(m)
		if int(st["claim"]) >= 0 or st["bust"]:
			continue
		var v := _isru_modificato(p, k, int(pf["isru"]), m)
		if v <= idratazione(p, m):
			out.append(m)
	return out

func _tiro_dimensione(p: int, k: String, n: int, tipo: String, blink: bool, gia := false) -> bool:
	var si: Dictionary = Dati.nodi[n]["sito"]
	var sz: int = int(si["sz"])
	if si["en"] == "Kreutz Sungrazer" or sz >= 6:
		diario("  %s: dimensione %d, successo automatico." % [Dati.nome_nodo(n), sz])
		return true
	var mod := 0
	var pl = pila(p, k)
	for c in pl["carte"]:
		var ab: String = Dati.lato(c).get("abil", "")
		if ab == "size_meno1":
			mod -= 1
		elif ab == "size_S_meno3" and si["sp"] == "S":
			mod -= 3
		elif ab == "size_D_meno2" and si["sp"] == "D":
			mod -= 2
		elif ab == "size_raygun_meno1" and tipo == "raygun":
			mod -= 1
	var d := _d6()
	var ok := d + mod <= sz
	diario("  Prospezione di %s (dimensione %d): dado %d%s → %s." % [Dati.nome_nodo(n), sz, d, (" %+d" % mod) if mod != 0 else "", "successo" if ok else "fallito"])
	eventi.append({"k": "dado", "dado": d})
	if not ok and not gia and (tipo == "buggy" or blink):
		d = _d6()
		ok = d + mod <= sz
		diario("    %s: nuovo tiro %d → %s." % ["Buggy" if tipo == "buggy" else "Blink Telescope", d, "successo" if ok else "fallito"])
	return ok

func claim_di(p: int) -> Array:
	var out := []
	for k in s["siti"]:
		if int(s["siti"][k]["claim"]) == p:
			out.append(int(k))
	return out

func _piazza_claim(p: int, n: int) -> void:
	var miei := claim_di(p)
	if miei.size() >= MAX_CLAIM:
		for m in miei:
			if not sito_info(m)["fab"]:
				sito_stato(m)["claim"] = -1
				diario("  Finiti i dischi: %s lascia il claim su %s." % [g(p)["nome"], Dati.nome_nodo(m)])
				break
	sito_stato(n)["claim"] = p
	diario("  %s piazza un claim su %s!" % [g(p)["nome"], Dati.nome_nodo(n)])
	eventi.append({"k": "claim", "p": p, "n": n})
	for j in s["giocatori"].size():
		if privilegio(j) == "tasse":
			g(j)["aqua"] += 1
			diario("  %s incassa la tassa: +1 Aqua." % g(j)["nome"])

func _op_industria(a: Dictionary) -> String:
	var e := _serve_op()
	if e != "":
		return e
	var p := corrente()
	var k: String = a.get("pila", "razzo")
	var pl = pila(p, k)
	if pl == null:
		return "Pila inesistente."
	var n: int = int(pl["pos"])
	if not Dati.nodi[n].has("sito"):
		return "Bisogna essere su un sito."
	var si := sito_info(n)
	if int(si["claim"]) != p or si["fab"]:
		return "Serve un tuo claim non ancora industrializzato."
	var z := zona(n)
	var rob := -1
	var raf := -1
	var senza_robonauta := false
	for j in pl["carte"].size():
		var c: Dictionary = pl["carte"][j]
		if c.get("crew", false):
			continue
		var m := Dati.mazzo_di(c["c"])
		if not Navigazione.operativa(pl["carte"], j, z, powersat(p), 0, true):
			continue
		if m == "robonaut" and (a.get("robonauta", -1) == -1 or int(a["robonauta"]) == int(c["u"])):
			rob = j
		if m == "refinery" and (a.get("raffineria", -1) == -1 or int(a["raffineria"]) == int(c["u"])):
			raf = j
			if Dati.lato(c).get("abil", "") == "no_robonaut_interni" and z <= 2:
				senza_robonauta = true
	if raf < 0 or (rob < 0 and not senza_robonauta):
		return "Servono un robonauta e una raffineria funzionanti (i radiatori non sono richiesti)."
	if claim_cubi(p) >= MAX_CUBI:
		return "Hai finito i cubi delle fabbriche."
	var u_rob: int = int(pl["carte"][rob]["u"]) if rob >= 0 else -1
	var u_raf: int = int(pl["carte"][raf]["u"])
	if pl["glitch"] and not _tiro_guasto(p, k):
		s["turno"]["op"] = true
		return ""
	s["turno"]["op"] = true
	# il guasto può aver tolto carte: si ritrovano robonauta e raffineria
	pl = pila(p, k)
	if pl == null:
		return ""
	rob = -1
	raf = -1
	for j in pl["carte"].size():
		if int(pl["carte"][j]["u"]) == u_rob:
			rob = j
		if int(pl["carte"][j]["u"]) == u_raf:
			raf = j
	if raf < 0 or (rob < 0 and not senza_robonauta):
		diario("  Il guasto ha messo fuori uso robonauta o raffineria: niente fabbrica.")
		return ""
	# dismette robonauta, raffineria e le loro catene di supporto (senza radiatori)
	var da_togliere := {}
	for j in [rob, raf]:
		if j < 0:
			continue
		var chs := Navigazione.catene(pl["carte"], j, z, powersat(p))
		var scelta: Array = chs[0]["carte"] if not chs.is_empty() else [j]
		for x in scelta:
			da_togliere[int(pl["carte"][x]["u"])] = true
	var ab_raf: String = Dati.lato(pl["carte"][raf]).get("abil", "")
	var uids := da_togliere.keys()
	for u in uids:
		var dv := trova_carta(p, int(u))
		if not dv.is_empty():
			_dismetti(p, dv[0], dv[1])
	sito_stato(n)["fab"] = true
	if ab_raf == "ilmenite_powersat" and not Dati.nodi[n]["sito"]["atm"] and int(Dati.nodi[n]["sito"]["sz"]) >= 8:
		g(p)["powersat"] = true
	if ab_raf == "ionosfera_powersat" and Dati.nodi[n]["sito"]["atm"]:
		g(p)["powersat"] = true
	var sp: String = Dati.nodi[n]["sito"]["sp"]
	diario("%s costruisce una fabbrica su %s (tipo %s, %s): prezzo di borsa ora %d." % [g(p)["nome"], Dati.nome_nodo(n), sp, Dati.NOME_SPETTRO[sp], prezzo(sp)])
	eventi.append({"k": "fabbrica", "p": p, "n": n})
	for j in s["giocatori"].size():
		if privilegio(j) == "tasse":
			g(j)["aqua"] += 1
			diario("  %s incassa la tassa: +1 Aqua." % g(j)["nome"])
	return ""

func claim_cubi(p: int) -> int:
	var c := 0
	for k in s["siti"]:
		if int(s["siti"][k]["claim"]) == p and s["siti"][k]["fab"]:
			c += 1
	return c

func fabbriche_di(p: int) -> Array:
	var out := []
	for k in s["siti"]:
		if int(s["siti"][k]["claim"]) == p and s["siti"][k]["fab"]:
			out.append(int(k))
	return out

func _op_produzione(a: Dictionary) -> String:
	var e := _serve_op()
	if e != "":
		return e
	var p := corrente()
	var id: String = a.get("id", "")
	var n := int(a.get("sito", -1))
	if not id in g(p)["mano"]:
		return "Carta non in mano."
	var si := sito_info(n)
	if not si["fab"]:
		return "Serve una fabbrica."
	if int(si["claim"]) != p and not puo_reato(p, n):
		return "La fabbrica è di un avversario."
	var sp_f: String = Dati.nodi[n]["sito"]["sp"]
	var sp_c: String = Dati.carte[id]["b"]["spec"]
	if sp_c != sp_f:
		return "Questa fabbrica (tipo %s) produce solo carte di tipo %s; la carta è di tipo %s." % [sp_f, sp_f, sp_c]
	# avamposto alla fabbrica
	var dest := ""
	for k in ["av1", "av2"]:
		var pl = pila(p, k)
		if pl != null and int(pl["pos"]) == n:
			dest = k
	if dest == "" and a.get("pila", "") in ["razzo"] and pila(p, "razzo") != null and int(pila(p, "razzo")["pos"]) == n:
		dest = "razzo"
	if dest == "":
		for k in ["av1", "av2"]:
			if pila(p, k) == null:
				dest = k
				g(p)["pile"][k] = {"pos": n, "carte": [], "ft": 0, "glitch": false}
				break
	if dest == "":
		return "Hai già due avamposti altrove: liberane uno."
	g(p)["mano"].erase(id)
	var c := {"c": id, "l": "b", "u": _nuovo_uid()}
	if Dati.carte[id]["mazzo"] == "radiator":
		c["o"] = a.get("o", "l")
	pila(p, dest)["carte"].append(c)
	if dest == "razzo":
		pila(p, dest)["bagnata"] = Dati.aggiungi_massa(float(pila(p, dest)["bagnata"]), Dati.massa(c))
		_limita_bagnata(p, pila(p, dest))
	s["turno"]["op"] = true
	diario("%s produce %s (lato nero) nella fabbrica di %s." % [g(p)["nome"], Dati.nome_carta(c), Dati.nome_nodo(n)])
	eventi.append({"k": "produzione", "p": p, "n": n})
	return ""

func costo_consegna(n: int) -> int:
	var zd: int = abs(zona(n) - 2)
	return 2 * zd + (1 if int(Dati.nodi[n]["sito"]["sz"]) >= 7 else 0)

func _op_consegna(a: Dictionary) -> String:
	var e := _serve_op()
	if e != "":
		return e
	var p := corrente()
	var uid := int(a.get("carta", -1))
	var dv := trova_carta(p, uid)
	if dv.is_empty():
		return "Carta non trovata."
	var k: String = dv[0]
	var pl = pila(p, k)
	var n: int = int(pl["pos"])
	if not sito_info(n)["fab"]:
		return "La pila deve essere su una fabbrica."
	var c: Dictionary = pl["carte"][dv[1]]
	if c.get("l", "w") != "b" or c.get("crew", false):
		return "Si consegnano solo carte sul lato nero."
	var costo := costo_consegna(n)
	if int(pl.get("ft", 0)) < costo:
		return "Servono %d serbatoi nella stessa pila." % costo
	if pl["glitch"] and not _tiro_guasto(p, k):
		s["turno"]["op"] = true
		return ""
	# il guasto può aver tolto carte: si ritrova la carta
	dv = trova_carta(p, uid)
	if dv.is_empty() or pila(p, k) == null:
		s["turno"]["op"] = true
		return ""
	pl = pila(p, k)
	pl["ft"] = int(pl["ft"]) - costo
	pl["carte"].remove_at(dv[1])
	if k == "razzo":
		pl["bagnata"] = max(Dati.aggiungi_massa(float(pl["bagnata"]), -(costo + Dati.massa(c))), float(secca(pl)))
	pila(p, "leo")["carte"].append(c)
	s["turno"]["op"] = true
	diario("%s consegna %s in LEO da %s (spesi %d serbatoi)." % [g(p)["nome"], Dati.nome_carta(c), Dati.nome_nodo(n), costo])
	_pulisci_pila(p, k)
	return ""

# ---------------------------------------------------------------- azioni gratuite
## trasferimento di carico tra pile colocate. a: {da, a (pila destinazione o nuova), carte:[uid], ft:n, carburante:bool}
func _trasferisci(a: Dictionary) -> String:
	var p := corrente()
	var da: String = a.get("da", "")
	var verso: String = a.get("a", "")
	var src = pila(p, da)
	if src == null:
		return "Pila di partenza inesistente."
	var pos: int = int(src["pos"])
	if verso == "leo" and pos != Dati.leo:
		return "La pila LEO è solo in orbita bassa."
	var dst = pila(p, verso)
	if dst != null and int(dst["pos"]) != pos:
		return "Le due pile non sono nello stesso spazio."
	var uids: Array = a.get("carte", [])
	var ft := int(a.get("ft", 0))
	var da_aqua := da == "leo"
	if da_aqua:
		if ft > int(g(p)["aqua"]):
			return "Non hai abbastanza Aqua."
	elif ft > int(src.get("ft", 0)):
		return "Non ci sono abbastanza serbatoi."
	for u in uids:
		var ok := false
		for c in src["carte"]:
			if int(c["u"]) == int(u):
				ok = true
				if int(u) in s["turno"]["mossi"] and verso == "razzo" and s["turno"]["mosso"]:
					return "Questa carta si è già mossa in questo turno."
		if not ok:
			return "Carta non trovata nella pila."
	if src["glitch"] and da != "leo":
		if not _tiro_guasto(p, da):
			return ""
		src = pila(p, da)
		if src == null:
			return ""
	var nuova := dst == null
	if nuova:
		if verso == "leo":
			return "Pila LEO mancante."
		g(p)["pile"][verso] = {"pos": pos, "carte": [], "ft": 0, "glitch": false}
		dst = pila(p, verso)
		if verso == "razzo":
			dst["bagnata"] = 1.0
			dst["grado"] = "blu"
	var tolte := 0
	for u in uids:
		for j in src["carte"].size():
			if int(src["carte"][j]["u"]) == int(u):
				var c: Dictionary = src["carte"][j]
				src["carte"].remove_at(j)
				tolte += Dati.massa(c)
				dst["carte"].append(c)
				if verso == "razzo":
					dst["bagnata"] = Dati.aggiungi_massa(float(dst["bagnata"]), Dati.massa(c))
					_limita_bagnata(p, dst)
				break
	if da_aqua:
		g(p)["aqua"] -= ft
	else:
		src["ft"] = int(src["ft"]) - ft
		tolte += ft
	if da == "razzo" and src.has("bagnata"):
		src["bagnata"] = max(Dati.aggiungi_massa(float(src["bagnata"]), -tolte), float(secca(src)))
	if verso == "razzo" and a.get("carburante", false):
		if nuova:
			dst["bagnata"] = float(secca(dst))
		_aggiungi_carburante(dst, ft, "blu")
	elif verso == "leo":
		g(p)["aqua"] += ft
	else:
		dst["ft"] = int(dst.get("ft", 0)) + ft
		if verso == "razzo":
			dst["bagnata"] = Dati.aggiungi_massa(float(dst["bagnata"]), ft)
	if verso == "razzo":
		dst["bagnata"] = max(float(dst["bagnata"]), float(secca(dst)))
	_pulisci_pila(p, da)
	diario("%s trasferisce carico: %s → %s%s." % [g(p)["nome"], NOME_PILA[da], NOME_PILA[verso],
		(" (%d serbatoi%s)" % [ft, " come carburante" if a.get("carburante", false) and verso == "razzo" else ""]) if ft > 0 else ""])
	_deposita_glorie(p)
	return ""

func _serbatoi(a: Dictionary) -> String:
	var p := corrente()
	var pl = pila(p, "razzo")
	if pl == null:
		return "Serve il razzo."
	var n := int(a.get("n", 1))
	if a.get("verso", "carb") == "carb":
		if int(pl["ft"]) < n:
			return "Non ci sono abbastanza serbatoi a bordo."
		pl["ft"] = int(pl["ft"]) - n
		if pl.get("grado", "blu") == "grigio":
			pass
		diario("%s converte %d serbatoi in carburante." % [g(p)["nome"], n])
	else:
		if pl.get("grado", "blu") == "grigio":
			return "Il carburante sporco non si rimette nei serbatoi."
		var dopo := secca(pl) + n
		if float(pl["bagnata"]) < float(dopo) - 0.001:
			return "Non c'è abbastanza carburante."
		pl["ft"] = int(pl["ft"]) + n
		diario("%s rimette %d serbatoi di carburante nei serbatoi di carico." % [g(p)["nome"], n])
	return ""

func _fogg(a: Dictionary) -> String:
	var p := corrente()
	var pl = pila(p, "razzo")
	if pl == null:
		return "Serve il razzo."
	var uids: Array = a.get("carte", [])
	for u in uids:
		for j in pl["carte"].size():
			var c: Dictionary = pl["carte"][j]
			if int(c["u"]) == int(u) and not c.get("crew", false):
				pl["carte"].remove_at(j)
				g(p)["mano"].append(c["c"])
				diario("%s macina %s nel serbatoio (Phileas Fogg): diventa carburante sporco." % [g(p)["nome"], Dati.nome_carta(c)])
				break
	pl["grado"] = "grigio"
	return ""

func _colonia(a: Dictionary) -> String:
	var p := corrente()
	var uid := int(a.get("carta", -1))
	var dv := trova_carta(p, uid)
	if dv.is_empty():
		return "Equipaggio non trovato."
	var pl = pila(p, dv[0])
	var n: int = int(pl["pos"])
	var si := sito_info(n)
	if not si["fab"] or int(si["claim"]) != p or si["col"]:
		return "Serve una tua fabbrica senza colonia."
	if Dati.nodi[n]["sito"]["en"] == "Kreutz Sungrazer":
		return "Colonizzare la cometa radente è un reato."
	var c: Dictionary = pl["carte"][dv[1]]
	if not c.get("crew", false):
		return "Serve un umano."
	_dismetti(p, dv[0], dv[1])
	sito_stato(n)["col"] = true
	diario("%s fonda una colonia su %s! L'equipaggio torna in LEO." % [g(p)["nome"], Dati.nome_nodo(n)])
	eventi.append({"k": "colonia", "p": p, "n": n})
	return ""

func _salto_claim(a: Dictionary) -> String:
	var p := corrente()
	var n := int(a.get("sito", -1))
	if not puo_reato(p, n):
		return "Serve un tuo umano sul sito, il privilegio di fuorilegge e nessun umano avversario."
	var si := sito_info(n)
	if int(si["claim"]) < 0 or int(si["claim"]) == p or si["fab"]:
		return "Qui non c'è un claim avversario non industrializzato."
	var vecchio: int = si["claim"]
	sito_stato(n)["claim"] = p
	diario("%s salta il claim di %s su %s (reato)." % [g(p)["nome"], g(vecchio)["nome"], Dati.nome_nodo(n)])
	return ""

func _carica_gloria(a: Dictionary) -> String:
	var p := corrente()
	var uid := int(a.get("carta", -1))
	var dv := trova_carta(p, uid)
	if dv.is_empty():
		return "Equipaggio non trovato."
	var pl = pila(p, dv[0])
	var c: Dictionary = pl["carte"][dv[1]]
	var n: int = int(pl["pos"])
	if not c.get("crew", false) or not Dati.nodi[n].has("sito"):
		return "Serve un equipaggio su un sito."
	if int(c.get("g", -1)) >= 0:
		return "L'equipaggio porta già una Gloria."
	var z := zona(n)
	if s["glorie"][z]["stato"] != "mappa":
		return "La Gloria di questa zona è già stata presa."
	if sito_info(n).get("umani_prima", false):
		return "Su questo sito erano già scesi umani prima: niente Gloria."
	c["g"] = z
	s["glorie"][z] = {"stato": "portata", "p": p}
	diario("%s carica la Gloria di %s! Riportala in LEO per la parata (vale %d invece di 1)." % [g(p)["nome"], Dati.ZONE[z], Dati.GLORIA_ALTA[z]])
	eventi.append({"k": "gloria", "p": p, "z": z})
	return ""

func _deposita_glorie(p: int) -> void:
	var leo: Dictionary = pila(p, "leo")
	for k in PILE:
		var pl = pila(p, k)
		if pl == null or int(pl["pos"]) != Dati.leo:
			continue
		for c in pl["carte"]:
			if c.get("crew", false) and int(c.get("g", -1)) >= 0:
				var z: int = c["g"]
				g(p)["glorie"].append({"z": z, "v": Dati.GLORIA_ALTA[z]})
				s["glorie"][z] = {"stato": "presa", "p": p}
				c["g"] = -1
				diario("Parata trionfale! %s deposita la Gloria di %s: %d PV." % [g(p)["nome"], Dati.ZONE[z], Dati.GLORIA_ALTA[z]])
				eventi.append({"k": "parata", "p": p, "z": z})

func _scarta(a: Dictionary) -> String:
	var p := corrente()
	var id: String = a.get("id", "")
	if not id in g(p)["mano"]:
		return "Carta non in mano."
	g(p)["mano"].erase(id)
	s["mazzi"][Dati.carte[id]["mazzo"]].append(id)
	diario("%s scarta %s in fondo al mazzo." % [g(p)["nome"], Testi.nome_carta(Dati.carte[id]["w"]["nome"])])
	return ""

func _dismetti_volontario(a: Dictionary) -> String:
	var p := corrente()
	var uid := int(a.get("carta", -1))
	var dv := trova_carta(p, uid)
	if dv.is_empty():
		return "Carta non trovata."
	var c: Dictionary = pila(p, dv[0])["carte"][dv[1]]
	if c.get("crew", false):
		if not puo_reato(p, int(pila(p, dv[0])["pos"])) and privilegio(p) != "felonious":
			return "Dismettere un umano è un reato (omicidio/suicidio)."
		if s["turno"]["omicidio"]:
			return "Solo una volta per turno."
		s["turno"]["omicidio"] = true
	if dv[0] == "leo":
		return "Le carte in LEO si vendono o restano lì."
	diario("%s dismette %s (torna in mano)." % [g(p)["nome"], Dati.nome_carta(c)])
	_dismetti(p, dv[0], dv[1])
	return ""

func _ripara(a: Dictionary) -> String:
	var p := corrente()
	var k: String = a.get("pila", "")
	var pl = pila(p, k)
	if pl == null or not pl["glitch"]:
		return "Nessun guasto da riparare."
	if not umani_in(p, int(pl["pos"])) and privilegio(p) != "scrum":
		return "Serve un umano nello stesso spazio."
	pl["glitch"] = false
	diario("%s ripara il guasto della %s." % [g(p)["nome"], NOME_PILA[k]])
	return ""

func _sporco(a: Dictionary) -> String:
	var p := corrente()
	var pl = pila(p, "razzo")
	if pl == null:
		return "Serve il razzo."
	var n: int = int(pl["pos"])
	if not Dati.nodi[n].has("sito"):
		return "Il razzo deve essere su un sito."
	var ok: bool = sito_info(n)["fab"] and int(sito_info(n)["claim"]) == p
	if not ok:
		ok = not piattaforme(p, "razzo").is_empty()
	if not ok:
		return "Serve una fabbrica o una carta funzionante con piattaforma ISRU."
	var sporco_ok := false
	var crew_only := true
	for c in pl["carte"]:
		var sp = Dati.lato(c).get("spinta")
		if sp is Dictionary and sp.get("dirt", false):
			sporco_ok = true
			if not c.get("crew", false):
				crew_only = false
	if not sporco_ok:
		return "Serve un propulsore a sporcizia."
	var q := int(a.get("n", 1))
	if crew_only:
		if s["turno"]["sporco_crew"]:
			return "L'equipaggio carica sporcizia una volta per turno."
		s["turno"]["sporco_crew"] = true
		q = 1
	pl["grado"] = "grigio"
	_aggiungi_carburante(pl, q, "grigio")
	diario("%s carica %d serbatoi di sporcizia (regolite) su %s." % [g(p)["nome"], q, Dati.nome_nodo(n)])
	return ""

func _mooncable(a: Dictionary) -> String:
	var p := corrente()
	if privilegio(p) != "mooncable" or s["turno"]["mooncable"]:
		return "Non disponibile."
	var pl = pila(p, "razzo")
	if pl == null or int(pl["pos"]) != Dati.leo:
		return "Il razzo deve essere in LEO."
	var crew_only := true
	var sporco_ok := false
	for c in pl["carte"]:
		var sp = Dati.lato(c).get("spinta")
		if sp is Dictionary and sp.get("dirt", false):
			sporco_ok = true
			if not c.get("crew", false):
				crew_only = false
	if not sporco_ok:
		return "Serve un propulsore a sporcizia."
	s["turno"]["mooncable"] = true
	var q := 1 if crew_only else 7
	_aggiungi_carburante(pl, q, "grigio")
	diario("%s usa il Mooncable: +%d serbatoi di sporcizia." % [g(p)["nome"], q])
	return ""

func _martian(a: Dictionary) -> String:
	var p := corrente()
	if s["turno"]["martian"]:
		return "Una sola volta per turno."
	var uid := int(a.get("carta", -1))
	var dv := trova_carta(p, uid)
	if dv.is_empty():
		return "Equipaggio non trovato."
	var pl = pila(p, dv[0])
	var n: int = int(pl["pos"])
	var m := int(a.get("sito", -1))
	if not m in Dati.vicini_buggy.get(n, []):
		return "Non c'è una strada per buggy verso quel sito."
	var buggy := false
	for pf in piattaforme(p, dv[0]):
		if pf["tipo"] == "buggy":
			buggy = true
	if not buggy:
		return "Serve un buggy funzionante."
	var dest := ""
	for k in ["av1", "av2"]:
		var q = pila(p, k)
		if q != null and int(q["pos"]) == m:
			dest = k
	if dest == "":
		for k in ["av1", "av2"]:
			if pila(p, k) == null:
				dest = k
				g(p)["pile"][k] = {"pos": m, "carte": [], "ft": 0, "glitch": false}
				break
	if dest == "":
		return "Nessun avamposto libero."
	var c: Dictionary = pl["carte"][dv[1]]
	pl["carte"].remove_at(dv[1])
	pila(p, dest)["carte"].append(c)
	s["turno"]["martian"] = true
	sito_stato(m)["umani"] = true
	diario("%s guida l'equipaggio su strada da %s a %s (The Martian)." % [g(p)["nome"], Dati.nome_nodo(n), Dati.nome_nodo(m)])
	_pulisci_pila(p, dv[0])
	return ""

## trasforma il razzo in un avamposto (E6): libera il posto per un nuovo razzo
func _in_avamposto(a: Dictionary) -> String:
	var p := corrente()
	var pl = pila(p, "razzo")
	if pl == null:
		return "Non hai un razzo."
	var dest := ""
	for k in ["av1", "av2"]:
		if pila(p, k) == null:
			dest = k
			break
	if dest == "":
		return "Hai già due avamposti."
	var nuovo := {"pos": pl["pos"], "carte": pl["carte"], "ft": int(pl.get("ft", 0)), "glitch": pl["glitch"]}
	# il carburante a bordo diventa serbatoi (se è acqua), altrimenti va perso
	if pl.get("grado", "blu") != "grigio":
		var w := float(pl["bagnata"])
		var d := secca(pl)
		var extra := 0
		while Dati.aggiungi_massa(float(d + extra), 1) <= w + 0.001 and float(d + extra + 1) <= w + 0.001:
			extra += 1
		nuovo["ft"] = int(nuovo["ft"]) + extra
	g(p)["pile"][dest] = nuovo
	g(p)["pile"].erase("razzo")
	diario("%s trasforma il razzo in %s a %s." % [g(p)["nome"], NOME_PILA[dest], Dati.nome_nodo(int(nuovo["pos"]))])
	return ""

func _orienta(a: Dictionary) -> String:
	return "Il radiatore cambia orientamento solo per ablazione o Phileas Fogg."

# ---------------------------------------------------------------- movimento
## opzioni di spinta del razzo del giocatore
func opzioni_razzo(p: int) -> Array:
	var pl = pila(p, "razzo")
	if pl == null:
		return []
	return Navigazione.opzioni_spinta(s, p, pl["carte"], int(pl["pos"]), float(pl["bagnata"]), secca(pl))

func contesto_movimento(p: int) -> Dictionary:
	var pl = pila(p, "razzo")
	var fabbriche := {}
	for k in s["siti"]:
		var v: Dictionary = s["siti"][k]
		if v["fab"] and (int(v["claim"]) == p or puo_reato(p, int(k)) or s.get("opzioni", {}).get("fabbriche_aperte", false)):
			fabbriche[int(k)] = v["col"] or powersat(p)
	var pos: int = int(pl["pos"])
	var si := sito_info(pos)
	return {"stagione": stagione(), "fabbriche": fabbriche,
		"fabbrica_partenza": si["fab"] and (int(si["claim"]) == p or puo_reato(p, pos)),
		"fabbrica_sicura": si["col"] or powersat(p),
		"ft_sito": ft_sul_sito(p, pos), "costo_razzoplano": costo_razzoplano(p)}

## serbatoi d'acqua del giocatore fermi sul sito (negli avamposti), utilizzabili per il razzoplano
func ft_sul_sito(p: int, n: int) -> int:
	var tot := 0
	for k in ["av1", "av2"]:
		var av = pila(p, k)
		if av != null and int(av["pos"]) == n:
			tot += int(av.get("ft", 0))
	return tot

## costo del decollo con razzoplano ad acetilene: il doppio della massa bagnata iniziale del razzo
func costo_razzoplano(p: int) -> int:
	var pl = pila(p, "razzo")
	if pl == null:
		return 9999
	return 2 * int(ceil(float(pl["bagnata"])))

func destinazioni(p: int, oi: int, verso := {}) -> Dictionary:
	var pl = pila(p, "razzo")
	if pl == null:
		return {}
	var opz := opzioni_razzo(p)
	if oi < 0 or oi >= opz.size():
		return {}
	var o: Dictionary = opz[oi]
	var carb := float(Dati.passi_carburante(float(o["bagnata_dopo_post"]), secca(pl)))
	if o["sporco"] == false and pl.get("grado", "blu") == "grigio" and carb > 0:
		# propulsore ad acqua con carburante sporco: può solo veleggiare
		carb = 0.0
	var ctx := contesto_movimento(p)
	if not verso.is_empty():
		ctx["verso"] = verso
	return Navigazione.destinazioni(s, p, int(pl["pos"]), o, carb, ctx)

## esegue il movimento: a = {opz: indice, dest: nodo, finao: bool}
func _muovi(a: Dictionary) -> String:
	var p := corrente()
	if s["turno"]["mosso"]:
		return "Il razzo si è già mosso in questo turno."
	var pl = pila(p, "razzo")
	if pl == null:
		return "Non hai un razzo."
	if secca(pl) > 23:
		return "Massa secca oltre 23: il razzo non può muoversi."
	if float(pl["bagnata"]) > 32.0:
		return "Massa bagnata oltre 32: il razzo non può muoversi."
	for c in pl["carte"]:
		if int(c["u"]) in s["turno"]["mossi"]:
			return "Una carta del razzo si è già mossa in questo turno."
	var oi := int(a.get("opz", 0))
	var opz := opzioni_razzo(p)
	if oi < 0 or oi >= opz.size():
		return "Propulsore non valido."
	var o: Dictionary = opz[oi]
	var dests := destinazioni(p, oi)
	var dest := int(a.get("dest", -1))
	if not dests.has(dest):
		return "Destinazione non raggiungibile in questo turno."
	var info: Dictionary = dests[dest]
	s["turno"]["mosso"] = true
	var finao: bool = a.get("finao", false)
	var partenza: int = int(pl["pos"])
	var decollo: String = info.get("decollo", "")
	var sicura: bool = contesto_movimento(p)["fabbrica_sicura"]
	var da_pagare := costo_razzoplano(p)   # massa bagnata iniziale, prima della postcombustione
	# postcombustione
	if o["post"]:
		pl["bagnata"] = Dati.scendi(float(pl["bagnata"]), int(o["post_costo"]))
	if decollo == "razzoplano":
		var pagati := da_pagare
		for k in ["av1", "av2"]:
			var av = pila(p, k)
			if av != null and int(av["pos"]) == partenza and da_pagare > 0:
				var q: int = min(int(av.get("ft", 0)), da_pagare)
				av["ft"] = int(av["ft"]) - q
				da_pagare -= q
				if av["carte"].is_empty() and int(av["ft"]) == 0:
					g(p)["pile"].erase(k)
		diario("%s decolla con i razzoplani ad acetilene della fabbrica: %d serbatoi d'acqua spesi sul posto." % [g(p)["nome"], pagati])
	var bag0 := float(pl["bagnata"])
	diario("%s accende %s (spinta netta %d, consumo %s) e parte da %s." % [g(p)["nome"], o["testo"], o["netta"], _testo_cons(o["consumo"]), Dati.nome_nodo(partenza)])
	var perc: Array = info["percorso"]
	var finito_a := partenza
	var vivo := true
	for idx in range(1, perc.size()):
		var n: int = perc[idx]
		var nd: Dictionary = Dati.nodi[n]
		finito_a = n
		pl["pos"] = n
		eventi.append({"k": "passo", "p": p, "n": n})
		if idx == 1 and decollo in ["assistito", "razzoplano"] and not sicura:
			if not _pericolo(p, "razzo", finao, "decollo assistito dalla fabbrica"):
				vivo = false
				break
		if nd.has("fb") or nd["t"] == "venus":
			if pl["glitch"]:
				if not _tiro_guasto(p, "razzo"):
					vivo = false
					break
		if nd.get("hz", "") == "aero":
			# le vele bruciano in aerofrenata
			var j: int = pl["carte"].size() - 1
			while j >= 0:
				if Dati.lato(pl["carte"][j]).get("vela", false):
					diario("  La vela %s brucia nell'atmosfera." % Dati.nome_carta(pl["carte"][j]))
					_dismetti(p, "razzo", j, "aerofreno")
					pl = pila(p, "razzo")
					if pl == null:
						break
				j -= 1
			if pl == null:
				vivo = false
				break
			var sicuro := false
			for c in pl["carte"]:
				if Dati.lato(c).get("abil", "") == "aerofreno_sicuro":
					sicuro = true
			if not sicuro and not _pericolo(p, "razzo", finao, "aerofrenata"):
				vivo = false
				break
		elif nd.has("hz") and not (idx == 1 and decollo in ["assistito", "razzoplano"]):
			if not _pericolo(p, "razzo", finao, "pericolo di schianto"):
				vivo = false
				break
		if nd["t"] == "radhaz":
			var d := _d6()
			var forza: int = d - max(int(o["netta"]), 0) + (2 if stagione() == "rosso" else 0)
			diario("  Fascia di radiazione: dado %d - spinta %d%s = %d." % [d, max(int(o["netta"]), 0), " +2 (stagione rossa)" if stagione() == "rosso" else "", forza])
			eventi.append({"k": "fascia", "dado": d})
			var j: int = pl["carte"].size() - 1
			while j >= 0:
				var c: Dictionary = pl["carte"][j]
				if not c.get("crew", false) and not Dati.lato(c).get("vela", false) and Dati.radhard(c) < forza:
					diario("    %s viene distrutto dalle radiazioni (resistenza %d)." % [Dati.nome_carta(c), Dati.radhard(c)])
					_dismetti(p, "razzo", j, "fascia")
					pl = pila(p, "razzo")
					if pl == null:
						break
				j -= 1
			if pl == null:
				vivo = false
				break
			# se il propulsore attivo non funziona più, ci si ferma
			if not _propulsore_ok(p, o):
				diario("  Il propulsore non funziona più: il razzo si ferma qui.")
				break
		if idx == perc.size() - 1 and nd.has("sito") and info["via"] == "atterraggio assistito" and not contesto_movimento(p)["fabbriche"].get(n, false):
			if not _pericolo(p, "razzo", finao, "atterraggio assistito dalla fabbrica"):
				vivo = false
				break
	if not vivo:
		eventi.append({"k": "distrutto", "p": p})
		return ""
	pl = pila(p, "razzo")
	if pl == null:
		return ""
	# carburante consumato (arrotondato per eccesso)
	var usato := int(info["carb"])
	if finito_a != int(perc[perc.size() - 1]):
		usato = int(ceil(float(info["carb"]) * 0.5))
	pl["bagnata"] = max(Dati.scendi(bag0, usato), float(secca(pl)))
	for c in pl["carte"]:
		s["turno"]["mossi"].append(int(c["u"]))
	var arrivo := Dati.nome_nodo(finito_a)
	diario("  Arriva a %s: %d accensioni, %d passi di carburante%s." % [arrivo, info["accensioni"], usato, (", " + info["via"]) if info["via"] != "" else ""])
	if Dati.nodi[finito_a].has("sito") and umani(pl):
		var st := sito_stato(finito_a)
		st["umani_prima"] = st.get("umani", false)
		st["umani"] = true
	_deposita_glorie(p)
	eventi.append({"k": "arrivo", "p": p, "n": finito_a})
	return ""

func _propulsore_ok(p: int, o: Dictionary) -> bool:
	var pl = pila(p, "razzo")
	if pl == null:
		return false
	for x in opzioni_razzo(p):
		if x["testo"] == o["testo"]:
			return true
	return false

func _testo_cons(c: float) -> String:
	if abs(c - round(c)) < 0.001:
		return str(int(round(c)))
	for den in [2, 3, 4, 5, 8, 10, 16, 20, 40]:
		var num := int(round(c * den))
		if abs(c - float(num) / den) < 0.0001:
			return "%d/%d" % [num, den]
	return "%.2f" % c

# ================================================================ punteggio
func punteggio(i: int) -> Dictionary:
	var gettoni := 0
	var bonus_fab := 0
	var bonus_col := 0
	var fab := 0
	var claim := 0
	var col := 0
	for k in s["siti"]:
		var v: Dictionary = s["siti"][k]
		if int(v["claim"]) != i:
			continue
		var si: Dictionary = Dati.nodi[int(k)]["sito"]
		claim += 1
		gettoni += 1
		if v["fab"]:
			fab += 1
			gettoni += 1
			bonus_fab += prezzo(si["sp"]) if prezzo(si["sp"]) < 10 else 8
		if v["col"]:
			col += 1
			gettoni += 1
			if si.get("sub", false):
				bonus_col += 2
			elif si.get("astro", false):
				bonus_col += 1
	var razzo := 1 if pila(i, "razzo") != null else 0
	gettoni += razzo
	var glorie := 0
	for gl in g(i)["glorie"]:
		glorie += int(gl["v"])
	# una Gloria ancora a bordo di un umano vale il lato basso (1 PV)
	for k in PILE:
		var pl = pila(i, k)
		if pl == null:
			continue
		for c in pl["carte"]:
			if c.get("crew", false) and int(c.get("g", -1)) >= 0:
				glorie += 1
	var eroi: int = 2 * g(i)["eroi"].size()
	var tot: int = gettoni + bonus_fab + bonus_col + glorie + eroi
	return {"totale": tot, "gettoni": gettoni, "claim": claim, "fabbriche": fab, "colonie": col, "razzo": razzo,
		"bonus_fabbriche": bonus_fab, "bonus_colonie": bonus_col, "glorie": glorie, "eroi": eroi, "aqua": g(i)["aqua"]}

func classifica() -> Array:
	var l := []
	for i in s["giocatori"].size():
		var pt := punteggio(i)
		l.append([i, pt["totale"], pt["aqua"]])
	l.sort_custom(func(a, b): return [a[1], a[2]] > [b[1], b[2]])
	return l
