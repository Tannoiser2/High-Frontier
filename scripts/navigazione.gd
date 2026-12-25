class_name Navigazione
extends RefCounted
## Supporti (generatori, reattori, radiatori), catene di supporto, spinta netta e calcolo dei percorsi sulla mappa.
## Tutte le funzioni sono statiche e lavorano su una pila (lista di carte) e sullo stato di gioco.

## --------------------------------------------------------------- supporti
## Gruppi di requisiti di una carta: lista di gruppi; ogni gruppo è una lista di alternative.
## Simboli: B/P/X reattori (burst, plasma, esotico), e/p generatori (elettrico, a impulsi), T un therm di raffreddamento.
static func requisiti(c: Dictionary) -> Array:
	return Dati.lato(c).get("req", [])

static func fornisce(c: Dictionary) -> String:
	var d := Dati.lato(c)
	if not d.has("sub"):
		return ""
	return str(d["sub"])

static func e_solare(c: Dictionary) -> bool:
	var d := Dati.lato(c)
	if d.get("spinta") is Dictionary and d["spinta"].get("sol", false):
		return true
	if d.get("mod") is Dictionary and d["mod"].get("sol", false):
		return true
	return false

## una carta solare non funziona nella zona di Nettuno, salvo spinta Powersat
static func solare_ok(c: Dictionary, zona: int, powersat: bool) -> bool:
	if zona >= 8 and e_solare(c) and not powersat:
		return false
	return true

## Catene di supporto possibili per una carta nella pila.
## Ritorna una lista di {carte: [indici], therm: int} (therm = raffreddamento richiesto dall'intera catena)
static func catene(pila: Array, i: int, zona: int, powersat: bool, visita := []) -> Array:
	var c: Dictionary = pila[i]
	if not solare_ok(c, zona, powersat):
		return []
	var gruppi := requisiti(c)
	var therm := 0
	var altri := []
	for g in gruppi:
		if g.size() == 1 and g[0] == "T":
			therm += 1
		else:
			altri.append(g)
	var risultati := [{"carte": [i], "therm": therm}]
	var v2: Array = visita.duplicate()
	v2.append(i)
	for g in altri:
		var nuovi := []
		for r in risultati:
			for j in pila.size():
				if j == i:
					continue
				var f := fornisce(pila[j])
				var ok := false
				for sim in g:
					if sim in ["B", "P", "X"] and Dati.mazzo_di(pila[j]["c"]) == "reactor" and sim in f:
						ok = true
					elif sim in ["e", "p"] and Dati.mazzo_di(pila[j]["c"]) == "generator" and sim in f:
						ok = true
				if not ok:
					continue
				if j in v2 or j in r["carte"]:
					# catena circolare (es. generatore a impulsi e reattore): già soddisfatta
					var cc: Array = r["carte"].duplicate()
					if not j in cc:
						cc.append(j)
					nuovi.append({"carte": cc, "therm": r["therm"]})
					continue
				for sub in catene(pila, j, zona, powersat, v2):
					var cc: Array = r["carte"].duplicate()
					var th: int = r["therm"]
					for k in sub["carte"]:
						if not k in cc:
							cc.append(k)
							th += _therm_carta(pila[k])
					nuovi.append({"carte": cc, "therm": th})
		risultati = nuovi
		if risultati.is_empty():
			return []
	# elimina i doppioni
	var visti := {}
	var out := []
	for r in risultati:
		var k: Array = r["carte"].duplicate()
		k.sort()
		var key := str(k)
		if not visti.has(key):
			visti[key] = true
			out.append(r)
		if out.size() > 40:
			break
	return out

static func _therm_carta(c: Dictionary) -> int:
	var n := 0
	for g in requisiti(c):
		if g.size() == 1 and g[0] == "T":
			n += 1
	return n

## therm forniti dai radiatori funzionanti della pila
static func therm_pila(pila: Array, zona: int, powersat: bool) -> int:
	var tot := 0
	for i in pila.size():
		var c: Dictionary = pila[i]
		if Dati.mazzo_di(c["c"]) != "radiator":
			continue
		var req := requisiti(c)
		var ok := true
		for g in req:
			if g.size() == 1 and g[0] == "T":
				continue
			var trov := false
			for j in pila.size():
				if j != i and Dati.mazzo_di(pila[j]["c"]) == "generator" and "e" in fornisce(pila[j]):
					trov = true
			if not trov:
				ok = false
		if ok and solare_ok(c, zona, powersat):
			tot += Dati.therm_forniti(c)
	return tot

## la carta è funzionante (con almeno una catena raffreddata a sufficienza)?
static func operativa(pila: Array, i: int, zona: int, powersat: bool, therm_extra := 0, ignora_therm := false) -> bool:
	var th := therm_pila(pila, zona, powersat) + therm_extra
	for ch in catene(pila, i, zona, powersat):
		if ignora_therm or ch["therm"] <= th:
			return true
	return false

## --------------------------------------------------------------- spinta
## Opzioni di propulsione di una pila: una per ogni carta con triangolo di spinta e catena possibile.
## Ogni opzione: {carta, catena, base, netta, consumo, sporco, post_costo, ballerine, push, solare, testo}
static func opzioni_spinta(stato: Dictionary, p: int, pila: Array, pos: int, bagnata: float, secca: int) -> Array:
	var zona: int = int(Dati.nodi[pos]["z"])
	var powersat := Regole.ha_powersat(stato, p)
	var th := therm_pila(pila, zona, powersat)
	var out := []
	for i in pila.size():
		var d := Dati.lato(pila[i])
		var sp = d.get("spinta")
		if not sp is Dictionary:
			continue
		for ch in catene(pila, i, zona, powersat):
			for post in ([false, true] if int(sp.get("ab", 0)) > 0 else [false]):
				var cool: int = th + (1 if post else 0)
				if ch["therm"] > cool:
					continue
				var o := _calcola(stato, p, pila, i, ch, post, zona, powersat, bagnata, secca)
				if o.is_empty():
					continue
				out.append(o)
	# ordina: prima le più efficienti
	out.sort_custom(func(a, b): return [a["netta"], -a["consumo"]] > [b["netta"], -b["consumo"]])
	return out

static func _calcola(stato: Dictionary, p: int, pila: Array, i: int, ch: Dictionary, post: bool, zona: int, powersat: bool, bagnata: float, secca: int) -> Dictionary:
	var d := Dati.lato(pila[i])
	var sp: Dictionary = d["spinta"]
	var base: int = int(sp["base"])
	var netta := base
	var post_costo: int = int(sp.get("ab", 0)) if post else 0
	var bag := bagnata
	var passi := Dati.passi_carburante(bagnata, secca)
	if post:
		if passi < post_costo:
			return {}
		netta += 1
		bag = Dati.scendi(bagnata, post_costo)
	var cl := Dati.classe_peso(bag)
	netta += int(cl[1])
	var solare := bool(sp.get("sol", false))
	var mod_sp := 0
	var molt := 1.0
	for k in ch["carte"]:
		if k == i:
			continue
		var dk := Dati.lato(pila[k])
		var m = dk.get("mod")
		if m is Dictionary:
			if m.get("sol", false):
				solare = true
			mod_sp += int(m.get("spinta", 0))
			if m.get("cons") != null:
				molt *= Dati.frazione(m["cons"])
	if solare:
		if zona >= 8:
			if not powersat:
				return {}
			netta += -6
		else:
			netta += int(Dati.MOD_ZONA[zona])
	var push := bool(sp.get("push", false)) and powersat
	if push:
		netta += 1
	netta += mod_sp
	var consumo := Dati.frazione(sp["cons"]) * molt
	var testo := Dati.nome_carta(pila[i])
	if ch["carte"].size() > 1:
		var nomi := []
		for k in ch["carte"]:
			if k != i:
				nomi.append(Dati.nome_carta(pila[k]))
		testo += " + " + ", ".join(nomi)
	if post:
		testo += " (postcombustione)"
	return {"carta": i, "catena": ch["carte"], "therm": ch["therm"], "base": base, "netta": netta, "consumo": consumo,
		"sporco": bool(sp.get("dirt", false)), "post": post, "post_costo": post_costo, "ballerine": int(sp.get("pir", 0)),
		"push": push, "solare": solare, "classe": cl[0], "testo": testo, "vela": bool(d.get("vela", false)),
		"magsail": bool(d.get("magsail", false)), "bagnata_dopo_post": bag}

## --------------------------------------------------------------- percorsi
## Calcola tutte le destinazioni raggiungibili in questo turno.
## opz: opzione di spinta; carb: passi di carburante disponibili (dopo la postcombustione)
## ctx: {stagione, fabbriche_ok: {nodo: bool (colonizzata o powersat)}, vela, sito_partenza}
## Ritorna {nodo: {costo:[carb, pericoli, accensioni], percorso:[...], ...}}
static func destinazioni(stato: Dictionary, p: int, partenza: int, opz: Dictionary, carb: float, ctx: Dictionary) -> Dictionary:
	var N: int = max(int(opz["netta"]), 0)
	var cons: float = float(opz["consumo"])
	var stagione: String = ctx.get("stagione", "blu")
	var migliori := {}
	var dist := {}
	var heap := []   # [costo_tuple, stato]
	var s0 := {"n": partenza, "dir": "", "da": -1, "acc": 0, "bonus": 0, "pir": int(opz["ballerine"]), "carb": 0.0,
		"per": 0, "obe": false, "fasce": [], "prec": null, "via": "", "lungh": 0, "decollo": ""}
	_spingi(heap, s0)
	var sito_partenza = Dati.sito(partenza)
	var estratti := 0
	var scartati := 0
	# ricerca mirata (pianificatore): si scartano gli spazi che allontanano troppo dal bersaglio
	var verso: Dictionary = ctx.get("verso", {})
	var limite_verso: float = float(verso.get(partenza, 99.0)) + float(ctx.get("margine", 2.5))
	while not heap.is_empty():
		var st: Dictionary = _estrai(heap)
		# dominanza: uno stato nello stesso punto (stessa direzione e provenienza) già estratto con carburante
		# non superiore, accensioni non superiori e più bonus e piroette gratuite rende inutile questo
		var key := "%d|%s|%d|%s" % [st["n"], st["dir"], st["da"], st["obe"]]
		var dominato := false
		var etichette: Array = dist.get(key, [])
		for e in etichette:
			if e[0] <= st["acc"] and e[1] >= st["bonus"] and e[2] >= st["pir"] and e[3] <= st["per"]:
				dominato = true
				break
		if dominato:
			scartati += 1
			continue
		estratti += 1
		etichette.append([st["acc"], st["bonus"], st["pir"], st["per"]])
		dist[key] = etichette
		var n: int = st["n"]
		var nd: Dictionary = Dati.nodi[n]
		var fermabile: bool = not (nd["t"] == "burn" and nd.get("ld", 0) > 0)
		if n != partenza and fermabile:
			var c := [ceil(st["carb"] - 0.0001), st["per"], st["acc"], st["lungh"]]
			if not migliori.has(n) or _minore(c, migliori[n]["costo"]):
				migliori[n] = {"costo": c, "stato": st}
		if st.get("atterrato", false):
			continue
		for ad in Dati.adiacenti[n]:
			var m: int = ad["m"]
			if ad["lb"] == "0" or m == st["da"]:
				continue
			if not verso.is_empty() and float(verso.get(m, 99.0)) > limite_verso:
				continue
			var md: Dictionary = Dati.nodi[m]
			var ns := st.duplicate()
			ns["fasce"] = st["fasce"].duplicate()
			ns["prec"] = st
			ns["n"] = m
			ns["da"] = n
			ns["lungh"] = st["lungh"] + 1
			ns["via"] = ""
			# decollo da un sito
			if n == partenza and sito_partenza != null:
				var sz: int = int(sito_partenza["sz"])
				if sito_partenza.get("sin", "") != "" and Dati.STAGIONE.find(stagione) >= 0 and sito_partenza["sin"] != stagione:
					continue
				if N > sz:
					ns["via"] = "decollo"
					ns["decollo"] = "motore"
				elif ctx.get("fabbrica_partenza", false) and not (md["t"] == "burn" and md.get("ld", 0) > 0):
					ns["via"] = "decollo assistito"
					ns["decollo"] = "assistito"
					if not ctx.get("fabbrica_sicura", false):
						ns["per"] = st["per"] + 1
				elif ctx.get("fabbrica_partenza", false) and sito_partenza.get("atm", false) and int(ctx.get("ft_sito", 0)) >= int(ctx.get("costo_razzoplano", 9999)):
					# razzoplano ad acetilene (H6c): decollo assistito attraverso le caselle lander di un sito
					# con atmosfera, pagando in serbatoi sul posto il doppio della massa bagnata iniziale
					ns["via"] = "decollo con razzoplano"
					ns["decollo"] = "razzoplano"
					if not ctx.get("fabbrica_sicura", false):
						ns["per"] = st["per"] + 1
				else:
					continue
			# pivot
			if st["dir"] != "" and ad["la"] != "" and ad["la"] != st["dir"]:
				if not _paga(ns, 2, cons, N, true, false):
					continue
				ns["pivot"] = true
			# spazio di accensione
			if md["t"] == "burn":
				var ld: float = float(md.get("ld", 0))
				var fattore := 0.5 if ld == 0.5 else 1.0
				if not _paga(ns, 1, cons * fattore, N, false, ld > 0):
					continue
			# flyby
			if md.has("fb"):
				var fb = md["fb"]
				if str(fb) == "T":
					if not st["obe"]:
						ns["bonus"] = ns["bonus"] + int(opz["base"]) + (1 if opz["post"] else 0)
						ns["obe"] = true
				elif md["t"] == "venus" and stagione != "blu":
					pass
				else:
					ns["bonus"] = ns["bonus"] + int(fb)
			elif md["t"] == "venus" and stagione == "blu":
				ns["bonus"] = ns["bonus"] + 2
			# fasce di radiazione (vela magnetica: +1 bonus la prima volta)
			if md["t"] == "radhaz" and opz.get("magsail", false) and not m in ns["fasce"]:
				ns["fasce"].append(m)
				ns["bonus"] = ns["bonus"] + 1
			if md.has("hz"):
				if not (ns["decollo"] in ["assistito", "razzoplano"] and n == partenza):
					ns["per"] = ns["per"] + 1
			ns["dir"] = ad["lb"] if (md["t"] == "hohmann" and ad["lb"] != "0") else ""
			# atterraggio su un sito
			if md.has("sito"):
				var s: Dictionary = md["sito"]
				if s.get("sin", "") != "" and s["sin"] != stagione:
					continue
				var sz: int = int(s["sz"])
				var fab: bool = ctx.get("fabbriche", {}).has(m)
				var aerofreno: bool = ad["la"] == "0"
				if aerofreno:
					ns["via"] = "aerofrenata"
				elif N > sz:
					ns["via"] = "atterraggio a motore"
				elif fab and not (nd["t"] == "burn" and nd.get("ld", 0) > 0):
					ns["via"] = "atterraggio assistito"
					if not ctx["fabbriche"][m]:
						ns["per"] = ns["per"] + 1
				else:
					continue
				ns["atterrato"] = true
			if ns["carb"] > carb + 0.0001:
				continue
			# già dominato da uno stato estratto: inutile metterlo in coda
			var k2 := "%d|%s|%d|%s" % [m, ns["dir"], n, ns["obe"]]
			var dom2 := false
			for e in dist.get(k2, []):
				if e[0] <= ns["acc"] and e[1] >= ns["bonus"] and e[2] >= ns["pir"] and e[3] <= ns["per"]:
					dom2 = true
					break
			if dom2:
				continue
			_spingi(heap, ns)
	if OS.has_environment("CONTA"):
		print("estratti ", estratti, " scartati ", scartati)
	var out := {}
	for k in migliori:
		var st: Dictionary = migliori[k]["stato"]
		var perc := []
		var nodi_perc := []
		var x = st
		while x != null:
			nodi_perc.push_front(x["n"])
			x = x["prec"]
		out[k] = {"carb": int(migliori[k]["costo"][0]), "carb_esatto": st["carb"], "pericoli": st["per"], "accensioni": st["acc"],
			"bonus": st["bonus"], "percorso": nodi_perc, "via": st["via"] if st["via"] != "" or not st["decollo"] in ["assistito", "razzoplano"] else ("decollo assistito" if st["decollo"] == "assistito" else "decollo con razzoplano"),
			"decollo": st["decollo"], "atterrato": st.get("atterrato", false)}
	return out

## paga n accensioni (o un pivot): prima le piroette gratuite (solo pivot), poi i bonus (non per gli atterraggi), poi accensioni vere
static func _paga(ns: Dictionary, n: int, cons_per: float, N: int, e_pivot: bool, atterraggio: bool) -> bool:
	if e_pivot and ns["pir"] > 0:
		ns["pir"] = ns["pir"] - 1
		return true
	var resto := n
	if not atterraggio:
		var usa: int = min(ns["bonus"], resto)
		ns["bonus"] = ns["bonus"] - usa
		resto -= usa
	if resto <= 0:
		return true
	if ns["acc"] + resto > N:
		return false
	ns["acc"] = ns["acc"] + resto
	ns["carb"] = ns["carb"] + cons_per * resto
	return true

static func _minore(a: Array, b: Array) -> bool:
	for i in a.size():
		if a[i] != b[i]:
			return a[i] < b[i]
	return false

## coda di priorità (heap binario) su un numero solo: carburante, poi pericoli, accensioni, lunghezza
static func _spingi(h: Array, s: Dictionary) -> void:
	var pr: float = float(s["carb"]) * 1.0e9 + float(s["per"]) * 1.0e6 + float(s["acc"]) * 1.0e3 + float(s["lungh"])
	s["pr"] = pr
	h.append(s)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if pr < float(h[p]["pr"]):
			h[i] = h[p]
			i = p
		else:
			break
	h[i] = s

static func _estrai(h: Array) -> Dictionary:
	var top: Dictionary = h[0]
	var ultimo: Dictionary = h.pop_back()
	var n := h.size()
	if n > 0:
		var pu: float = ultimo["pr"]
		var i := 0
		while true:
			var l := 2 * i + 1
			if l >= n:
				break
			var m := l
			if l + 1 < n and float(h[l + 1]["pr"]) < float(h[l]["pr"]):
				m = l + 1
			if float(h[m]["pr"]) < pu:
				h[i] = h[m]
				i = m
			else:
				break
		h[i] = ultimo
	return top

## --------------------------------------------------------------- pianificatore di missione (più turni)
## Accensioni minime (e turni) da un nodo a tutti gli altri, potendo sostare negli incroci per cambiare direzione.
## Serve all'IA e al calcolatore di missione: non tiene conto di spinta e carburante.
static func distanze_missione(partenza: int, stagione := "rosso") -> Dictionary:
	var best := {}
	var h := []
	var visti := {}
	_spingi2(h, [0.0, 0, partenza, "", 0, -1])
	while not h.is_empty():
		var t: Array = _estrai2(h)
		var b: float = t[0]
		var turni: int = t[1]
		var n: int = t[2]
		var dr: String = t[3]
		var bon: int = t[4]
		var fr: int = t[5]
		var key := "%d|%s|%d|%d" % [n, dr, bon, fr]
		if visti.has(key):
			continue
		visti[key] = true
		if not best.has(n) or b < best[n][0] - 0.001 or (abs(b - best[n][0]) < 0.001 and turni < best[n][1]):
			best[n] = [b, turni]
		var nd: Dictionary = Dati.nodi[n]
		if Dati.nodi[n].has("sito") and n != partenza:
			# si può ripartire nel turno successivo
			pass
		if not (nd["t"] == "burn" and nd.get("ld", 0) > 0) and (dr != "" or bon > 0):
			_spingi2(h, [b, turni + 1, n, "", 0, -1])
		for ad in Dati.adiacenti[n]:
			var m: int = ad["m"]
			if ad["lb"] == "0" or m == fr:
				continue
			var costo := 0.0
			if dr != "" and ad["la"] != "" and ad["la"] != dr:
				costo += 2.0
			var md: Dictionary = Dati.nodi[m]
			var ingresso := 0.0
			if md["t"] == "burn":
				ingresso = 0.5 if float(md.get("ld", 0)) == 0.5 else 1.0
			var usa := 0
			if md.get("ld", 0) == 0:
				usa = int(min(bon, costo + ingresso))
			var fb := 0
			if md.has("fb") and str(md["fb"]) != "T":
				fb = int(md["fb"])
			if md["t"] == "venus" and stagione == "blu":
				fb = 2
			var nb: int = min(bon - usa + fb, 9)
			var ndr: String = ad["lb"] if md["t"] == "hohmann" else ""
			_spingi2(h, [b + costo + ingresso - usa, turni, m, ndr, nb, n])
	return best

static func _spingi2(h: Array, t: Array) -> void:
	h.append(t)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) / 2
		if [h[i][0], h[i][1]] < [h[p][0], h[p][1]]:
			var x = h[i]
			h[i] = h[p]
			h[p] = x
			i = p
		else:
			break

static func _estrai2(h: Array) -> Array:
	var top: Array = h[0]
	var ultimo = h.pop_back()
	if h.size() > 0:
		h[0] = ultimo
		var i := 0
		while true:
			var l := 2 * i + 1
			var r := l + 1
			var m := i
			if l < h.size() and [h[l][0], h[l][1]] < [h[m][0], h[m][1]]:
				m = l
			if r < h.size() and [h[r][0], h[r][1]] < [h[m][0], h[m][1]]:
				m = r
			if m == i:
				break
			var x = h[i]
			h[i] = h[m]
			h[m] = x
			i = m
	return top

## accensioni minime da ogni nodo verso un bersaglio (Dijkstra all'indietro; i cambi di direzione si fanno sostando)
static var _cache_verso := {}
static func distanze_verso(bersaglio: int) -> Dictionary:
	if _cache_verso.has(bersaglio):
		return _cache_verso[bersaglio]
	var dist := {bersaglio: 0.0}
	var h := []
	_spingi2(h, [0.0, 0, bersaglio, "", 0, -1])
	var fatti := {}
	while not h.is_empty():
		var t: Array = _estrai2(h)
		var m: int = t[2]
		if fatti.has(m):
			continue
		fatti[m] = true
		var md: Dictionary = Dati.nodi[m]
		var costo_m := 0.0
		if md["t"] == "burn":
			costo_m = 0.5 if float(md.get("ld", 0)) == 0.5 else 1.0
		for ad in Dati.adiacenti[m]:
			# arco n -> m percorribile se l'estremo in m non è "0"
			if ad["la"] == "0":
				continue
			var n: int = ad["m"]
			var v: float = float(t[0]) + costo_m
			if not dist.has(n) or v < dist[n] - 0.0001:
				dist[n] = v
				_spingi2(h, [v, 0, n, "", 0, -1])
	if _cache_verso.size() > 200:
		_cache_verso.clear()
	_cache_verso[bersaglio] = dist
	return dist

## spazi adiacenti (per raygun): raggiungibili senza passare per altri spazi, ignorando pericoli di schianto e accensioni di atterraggio
static func adiacenti_raygun(n: int) -> Array:
	var out := []
	var visti := {n: true}
	var coda := [n]
	while not coda.is_empty():
		var x: int = coda.pop_front()
		for ad in Dati.adiacenti[x]:
			var m: int = ad["m"]
			if visti.has(m):
				continue
			visti[m] = true
			var md: Dictionary = Dati.nodi[m]
			var trasparente: bool = md.get("hz", "") == "crash" or (md["t"] == "burn" and md.get("ld", 0) > 0)
			if trasparente and not md.has("sito"):
				coda.append(m)
			else:
				out.append(m)
	return out
