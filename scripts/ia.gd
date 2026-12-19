class_name IA
extends RefCounted
## Giocatore del computer. Strategia ispirata alla guida ufficiale e ai consigli della Player Aid:
## - parti presto con quello che hai, non aspettare la combinazione "perfetta";
## - scegli siti vicini, con idratazione adatta alla tua ISRU e dimensione che ti permetta di ripartire;
## - preferisci tipi spettrali senza fabbriche (prezzo di borsa e punti più alti);
## - porta un umano solo se serve (Gloria, atterraggi con molta spinta); paga il FINAO quando la missione vale;
## - con una fabbrica avviata, produci carte del suo tipo e vendile in LEO al prezzo di borsa.

const DESTINAZIONI_INIZIALI := ["Ceres", "Mars: north pole", "Flora", "Hertha", "Vesta", "Lutetia", "Deimos", "Phobos", "Eros", "Nereus"]

static var cache_dist := {}

static func distanze(n: int) -> Dictionary:
	if not cache_dist.has(n):
		cache_dist[n] = Navigazione.distanze_missione(n, "rosso")
		if cache_dist.size() > 60:
			cache_dist.erase(cache_dist.keys()[0])
	return cache_dist[n]

static func burns(da: int, a: int) -> float:
	var d := distanze(da)
	if d.has(a):
		return float(d[a][0])
	return 99.0

## valore di una carta in mano per un giocatore (per decidere cosa scartare o vendere)
static func valore_carta(r: Regole, i: int, id: String) -> int:
	var c: Dictionary = Dati.carte[id]
	var w: Dictionary = c["w"]
	var v := 3
	match c["mazzo"]:
		"thruster":
			var sp: Dictionary = w["spinta"]
			v = 4 + int(sp["base"]) - int(ceil(Dati.frazione(sp["cons"])))
		"robonaut":
			v = 8 - int(w["isru"][1]) * 1
			if str(w["isru"][0]).contains("raygun"):
				v += 2
		"refinery":
			v = 6
		_:
			v = 3
	v -= w.get("req", []).size()
	v -= int(w.get("massa", 0)) / 2
	if c["mazzo"] == supporto_mancante(r, i):
		v += 7
	# carte di tipo spettrale delle mie fabbriche: utili per la produzione
	var sp_b: String = c["b"].get("spec", "")
	for n in r.fabbriche_di(i):
		if Dati.nodi[n]["sito"]["sp"] == sp_b:
			v += 4
	return v


## ---------------------------------------------------------------- prontezza del "kit" di missione
## carte possedute (mano + LEO + razzo) come carte di pila
static func kit(r: Regole, i: int) -> Array:
	var out := []
	for c in _carte_disponibili(r, i):
		out.append(c)
	for id in r.g(i)["mano"]:
		out.append({"c": id, "l": "w", "o": "l", "u": -1})
	return out

## quanto il kit è pronto per una missione: propulsore, robonauta e raffineria funzionanti
static func prontezza(carte: Array, ps := false) -> float:
	var v := 0.0
	var prop := false
	var rob := 9
	var raf := false
	var parz := {"thruster": 0.0, "robonaut": 0.0, "refinery": 0.0}
	var forniti := ""
	var therm := 0
	for c in carte:
		forniti += Navigazione.fornisce(c)
		if Dati.mazzo_di(c["c"]) == "radiator":
			therm += Dati.therm_forniti(c)
	for j in carte.size():
		var c: Dictionary = carte[j]
		if c.get("crew", false):
			continue
		var m := Dati.mazzo_di(c["c"])
		if not parz.has(m):
			continue
		var ok := false
		if m == "thruster":
			ok = Navigazione.operativa(carte, j, 2, ps)
			prop = prop or ok
		elif m == "robonaut":
			ok = Navigazione.operativa(carte, j, 2, ps)
			if ok:
				rob = min(rob, int(Dati.lato(c)["isru"][1]))
		elif m == "refinery":
			ok = Navigazione.operativa(carte, j, 2, ps, 0, true)
			raf = raf or ok
		if not ok:
			# credito parziale: quanti requisiti sono già coperti dalle altre carte
			var req: Array = Navigazione.requisiti(c)
			var coperti := 0
			var th := 0
			for gr in req:
				var sod := false
				for sim in gr:
					if sim == "T":
						th += 1
						sod = th <= therm
					elif sim in forniti:
						sod = true
				if sod:
					coperti += 1
			var fr: float = float(coperti) / max(1, req.size())
			parz[m] = max(parz[m], 0.8 + 1.4 * fr)
	v += 3.0 if prop else parz["thruster"]
	v += (3.0 + (4 - rob) * 0.25) if rob < 9 else parz["robonaut"]
	v += 2.5 if raf else min(parz["refinery"], 2.0)
	return v

static func kit_completo(r: Regole, i: int) -> bool:
	return prontezza(kit(r, i), r.powersat(i)) >= 8.5

## guadagno di prontezza comprando la prima carta di un mazzo (con i supporti in omaggio)
static func guadagno_mazzo(r: Regole, i: int, m: String) -> float:
	if r.s["mazzi"][m].is_empty():
		return 0.0
	var base := kit(r, i)
	var ps := r.powersat(i)
	var p0 := prontezza(base, ps)
	var id: String = r.s["mazzi"][m][0]
	var nuovo := base.duplicate()
	nuovo.append({"c": id, "l": "w", "o": "l", "u": -1})
	var tipi := {}
	for gr in Dati.carte[id]["w"].get("req", []):
		for sim in gr:
			if sim in ["B", "P", "X"]:
				tipi["reactor"] = true
			elif sim in ["e", "p"]:
				tipi["generator"] = true
			elif sim == "T":
				tipi["radiator"] = true
	for mz in tipi:
		if not r.s["mazzi"][mz].is_empty():
			nuovo.append({"c": r.s["mazzi"][mz][0], "l": "w", "o": "h" if mz == "radiator" else "l", "u": -1})
	var g := prontezza(nuovo, ps) - p0
	# a parità, carte leggere
	g -= Dati.massa({"c": id, "l": "w", "o": "l"}) * 0.05
	return g

## carte della mano che non servono al kit (si possono vendere)
static func inutili(r: Regole, i: int) -> Array:
	var base := kit(r, i)
	var ps := r.powersat(i)
	var p0 := prontezza(base, ps)
	var out := []
	for id in r.g(i)["mano"]:
		var senza := []
		var tolto := false
		for c in base:
			if not tolto and c.get("u", 0) == -1 and c["c"] == id:
				tolto = true
				continue
			senza.append(c)
		if prontezza(senza, ps) >= p0 - 0.01:
			out.append(id)
	return out

## ---------------------------------------------------------------- scelta dell'azione
static func scegli_azione(r: Regole, i: int) -> Dictionary:
	var s := r.s
	var t: Dictionary = s["turno"]
	t["ia_passi"] = int(t.get("ia_passi", 0)) + 1
	if int(t["ia_passi"]) > 25:
		return {"t": "fine_turno"}
	var p := r.g(i)
	if not p.has("ia_mem"):
		p["ia_mem"] = {"bersaglio": -1}
	var mem: Dictionary = p["ia_mem"]
	# 0) gloria e parate
	var a := _gloria(r, i)
	if not a.is_empty():
		return a
	# 1) colonia (fine partita o se ho un umano su una mia fabbrica)
	a = _colonia(r, i)
	if not a.is_empty():
		return a
	# 2) bersaglio
	if int(mem["bersaglio"]) < 0 or not _bersaglio_valido(r, i, int(mem["bersaglio"])):
		mem["bersaglio"] = scegli_bersaglio(r, i)
	var bers: int = int(mem["bersaglio"])
	# 3) operazioni sul posto prima di muoversi (se il razzo è già al bersaglio)
	if not t["op"]:
		a = _operazione_sul_posto(r, i)
		if not a.is_empty():
			return a
	# 4) assemblaggio del razzo in LEO
	if not t["mosso"]:
		a = _assembla(r, i, bers)
		if not a.is_empty():
			return a
	# 5) movimento
	if not t["mosso"] and r.pila(i, "razzo") != null and bers >= 0:
		a = _movimento(r, i, bers)
		if not a.is_empty():
			return a
		t["mosso"] = true
		var raz = r.pila(i, "razzo")
		if raz != null and int(raz["pos"]) != Dati.leo and not Dati.nodi[int(raz["pos"])].has("sito"):
			mem["fermo"] = int(mem.get("fermo", 0)) + 1
			if int(mem["fermo"]) >= 3:
				mem["fermo"] = 0
				mem["bersaglio"] = -1
				return {"t": "in_avamposto"}
		else:
			mem["fermo"] = 0
	# 6) operazioni dopo il movimento
	if not t["op"]:
		a = _operazione_sul_posto(r, i)
		if not a.is_empty():
			return a
		a = _operazione_economica(r, i, bers)
		if not a.is_empty():
			return a
	# 7) scarti per poter partecipare alle aste
	if p["mano"].size() >= 5 and r.privilegio(i) != "skunkworks":
		var peggiore: String = p["mano"][0]
		var bv := 999
		for id in p["mano"]:
			var v := valore_carta(r, i, id)
			if v < bv:
				bv = v
				peggiore = id
		return {"t": "scarta", "id": peggiore}
	return {"t": "fine_turno"}

static func _bersaglio_valido(r: Regole, i: int, n: int) -> bool:
	var st := r.sito_info(n)
	if st["bust"]:
		return false
	if int(st["claim"]) >= 0 and int(st["claim"]) != i:
		return false
	if int(st["claim"]) == i and st["fab"]:
		return false
	return true

## carte che il giocatore può mettere sul razzo (LEO + razzo + mano)
static func _carte_disponibili(r: Regole, i: int) -> Array:
	var out := []
	for k in ["leo", "razzo"]:
		var pl = r.pila(i, k)
		if pl == null:
			continue
		for c in pl["carte"]:
			out.append(c)
	return out

static func migliore_isru(r: Regole, i: int, includi_mano := true) -> int:
	var best := 9
	for c in _carte_disponibili(r, i):
		var d := Dati.lato(c)
		if c.get("crew", false):
			for x in d["isru"]:
				best = min(best, int(x[1]))
		elif d.get("isru") != null:
			best = min(best, int(d["isru"][1]))
	if includi_mano:
		for id in r.g(i)["mano"]:
			var w: Dictionary = Dati.carte[id]["w"]
			if w.get("isru") != null:
				best = min(best, int(w["isru"][1]) + 0)
	return best

static func scegli_bersaglio(r: Regole, i: int) -> int:
	# ISRU dei robonauti che funzionano davvero (con i supporti posseduti)
	var isru := 9
	var k := kit(r, i)
	for j in k.size():
		var c: Dictionary = k[j]
		if c.get("crew", false):
			for x in Dati.lato(c)["isru"]:
				isru = min(isru, int(x[1]))
		elif Dati.mazzo_di(c["c"]) == "robonaut" and Navigazione.operativa(k, j, 2, r.powersat(i)):
			isru = min(isru, int(Dati.lato(c)["isru"][1]))
	var best := -1
	var bv := -999.0
	var pos := Dati.leo
	var razzo = r.pila(i, "razzo")
	if razzo != null:
		pos = int(razzo["pos"])
	var dist := distanze(pos)
	var esclusi: Array = r.g(i).get("ia_mem", {}).get("esclusi", [])
	for n in Dati.siti:
		if not _bersaglio_valido(r, i, n) or n in esclusi:
			continue
		var si: Dictionary = Dati.nodi[n]["sito"]
		if si.get("sin", "") != "":
			continue
		if str(si["it"]).begins_with("Luna") and int(r.s["primo"]) != i:
			continue
		var idr := r.idratazione(i, n)
		if isru > idr:
			continue
		var b: float = dist[n][0] if dist.has(n) else 99.0
		var turni: float = float(dist[n][1]) if dist.has(n) else 99.0
		if b > 9.0 or turni > 8:
			continue
		var v := 2.0
		var nf := r.num_fabbriche(si["sp"])
		v += [6.0, 4.0, 2.0, 1.5][min(nf, 3)]
		if int(si["sz"]) >= 6:
			v += 1.5   # successo automatico
		else:
			v += float(si["sz"]) * 0.25
		if int(si["sz"]) > 7:
			v -= 2.5   # difficile ripartire
		if si["en"] in DESTINAZIONI_INIZIALI:
			v += 1.0
		if r.s["glorie"][int(Dati.nodi[n]["z"])]["stato"] == "mappa":
			v += 0.8
		if int(r.sito_info(n)["claim"]) == i:
			v += 3.0   # già mio: va industrializzato
		var score := v / (1.0 + b * 0.9 + turni * 0.5)
		if score > bv:
			bv = score
			best = n
	return best

static func _gloria(r: Regole, i: int) -> Dictionary:
	var pl = r.pila(i, "razzo")
	if pl == null:
		return {}
	var n: int = int(pl["pos"])
	if not Dati.nodi[n].has("sito"):
		return {}
	var z: int = int(Dati.nodi[n]["z"])
	if r.s["glorie"][z]["stato"] != "mappa" or r.sito_info(n).get("umani_prima", false):
		return {}
	for c in pl["carte"]:
		if c.get("crew", false) and int(c.get("g", -1)) < 0:
			return {"t": "gloria", "carta": c["u"]}
	return {}

static func _colonia(r: Regole, i: int) -> Dictionary:
	for k in Regole.PILE:
		var pl = r.pila(i, k)
		if pl == null or k == "leo":
			continue
		var n: int = int(pl["pos"])
		var st := r.sito_info(n)
		if st["fab"] and int(st["claim"]) == i and not st["col"]:
			for c in pl["carte"]:
				if c.get("crew", false):
					var anni_rimasti := int(r.s["dischi"]) * 12 - int(r.s["sole"])
					var si: Dictionary = Dati.nodi[n]["sito"]
					if anni_rimasti < 14 or si.get("sub", false) or si.get("astro", false):
						return {"t": "colonia", "carta": c["u"]}
	return {}

## operazioni possibili nel luogo dove si trova una pila
static func _operazione_sul_posto(r: Regole, i: int) -> Dictionary:
	for k in ["razzo", "av1", "av2"]:
		var pl = r.pila(i, k)
		if pl == null:
			continue
		var n: int = int(pl["pos"])
		if not Dati.nodi[n].has("sito"):
			continue
		var st := r.sito_info(n)
		# industrializza
		if int(st["claim"]) == i and not st["fab"]:
			var ha_rob := false
			var ha_raf := false
			for c in pl["carte"]:
				var m := Dati.mazzo_di(c["c"])
				if m == "robonaut":
					ha_rob = true
				if m == "refinery":
					ha_raf = true
			if ha_rob and ha_raf:
				var prova := r.applica_prova({"t": "op_industria", "pila": k})
				if prova:
					return {"t": "op_industria", "pila": k}
		# prospezione
		if int(st["claim"]) < 0 and not st["bust"]:
			for pf in r.piattaforme(i, k):
				var siti := r.siti_prospettabili(i, k, pf)
				if n in siti:
					if str(Dati.nodi[n]["sito"]["it"]).begins_with("Luna") and int(r.s["primo"]) != i:
						continue
					var bers := [n]
					if pf["tipo"] == "raygun":
						bers = siti
					return {"t": "op_prospezione", "pila": k, "carta": pf["u"], "tipo": pf["tipo"], "siti": bers}
	# razzo fermo su un sito con poco carburante: rifornimento ISRU (o in fabbrica)
	var raz = r.pila(i, "razzo")
	if raz != null and Dati.nodi[int(raz["pos"])].has("sito") and r.carburante(i) < 12 and float(raz["bagnata"]) < 28.0:
		var n2: int = int(raz["pos"])
		var st2 := r.sito_info(n2)
		if st2["fab"] and int(st2["claim"]) == i:
			if r.applica_prova({"t": "op_rifornimento", "pila": "razzo", "tipo": "fabbrica", "dest": "razzo", "carburante": true}):
				return {"t": "op_rifornimento", "pila": "razzo", "tipo": "fabbrica", "dest": "razzo", "carburante": true}
		if r.applica_prova({"t": "op_rifornimento", "pila": "razzo", "tipo": "isru", "dest": "razzo", "carburante": true}):
			return {"t": "op_rifornimento", "pila": "razzo", "tipo": "isru", "dest": "razzo", "carburante": true}
	# produzione nelle fabbriche
	for n in r.fabbriche_di(i):
		var sp: String = Dati.nodi[n]["sito"]["sp"]
		for id in r.g(i)["mano"]:
			if Dati.carte[id]["b"].get("spec", "") == sp:
				var liberi := 0
				for k in ["av1", "av2"]:
					var q = r.pila(i, k)
					if q == null or int(q["pos"]) == n:
						liberi += 1
				if liberi > 0:
					return {"t": "op_produzione", "id": id, "sito": n, "o": "l"}
	# rifornimento alla fabbrica per poter consegnare
	for k in ["av1", "av2"]:
		var pl = r.pila(i, k)
		if pl == null:
			continue
		var n: int = int(pl["pos"])
		var st := r.sito_info(n)
		if not st["fab"] or int(st["claim"]) != i:
			continue
		var nere := []
		for c in pl["carte"]:
			if c.get("l", "w") == "b" and not c.get("crew", false):
				nere.append(c)
		if nere.is_empty():
			continue
		var costo := r.costo_consegna(n)
		if int(pl.get("ft", 0)) >= costo:
			return {"t": "op_consegna", "carta": nere[0]["u"]}
		return {"t": "op_rifornimento", "pila": k, "tipo": "fabbrica", "dest": k, "carburante": false}
	# vendi carte nere in LEO
	var leo: Dictionary = r.pila(i, "leo")
	for c in leo["carte"]:
		if c.get("l", "w") == "b" and not c.get("crew", false):
			return {"t": "op_mercato", "uid": c["u"]}
	return {}


## configurazione minima del razzo: propulsore migliore con la sua catena, robonauta e raffineria con le loro,
## i radiatori che servono. Le carte superflue restano in LEO (più leggero = più spinta e meno carburante).
static func configurazione(r: Regole, i: int, carte: Array) -> Array:
	var ps := r.powersat(i)
	var idx_rob := -1
	var idx_raf := -1
	var best_isru := 9
	for j in carte.size():
		var c: Dictionary = carte[j]
		if c.get("crew", false):
			continue
		var m := Dati.mazzo_di(c["c"])
		if m == "robonaut" and Navigazione.operativa(carte, j, 2, ps):
			var isru := int(Dati.lato(c)["isru"][1])
			if isru < best_isru:
				best_isru = isru
				idx_rob = j
		elif m == "refinery" and idx_raf < 0 and Navigazione.operativa(carte, j, 2, ps, 0, true):
			idx_raf = j
	var base := {}
	var therm_base := 0
	for j in [idx_rob, idx_raf]:
		if j < 0:
			continue
		var ch: Array = Navigazione.catene(carte, j, 2, ps)
		if ch.is_empty():
			continue
		for k in ch[0]["carte"]:
			base[k] = true
		if j == idx_rob:
			therm_base += int(ch[0]["therm"])
	var radiatori := []
	for j in carte.size():
		if Dati.mazzo_di(carte[j]["c"]) == "radiator":
			radiatori.append(j)
	radiatori.sort_custom(func(a, b): return Dati.therm_forniti(carte[a]) > Dati.therm_forniti(carte[b]))
	var migliore := []
	var mv := -INF
	for j in carte.size():
		var c: Dictionary = carte[j]
		if c.get("crew", false) or Dati.mazzo_di(c["c"]) != "thruster":
			continue
		for ch in Navigazione.catene(carte, j, 2, ps):
			var sel := base.duplicate()
			for k in ch["carte"]:
				sel[k] = true
			var serve_th: int = int(ch["therm"]) + therm_base
			var th := 0
			for rj in radiatori:
				if th >= serve_th:
					break
				sel[rj] = true
				th += Dati.therm_forniti(carte[rj])
			var pila := []
			for k in sel:
				pila.append(carte[k])
			var secca := 0
			for x in pila:
				secca += Dati.massa(x)
			secca = max(1, secca)
			var bag := float(Dati.aggiungi_massa(float(secca), 6))
			var opz := Navigazione.opzioni_spinta(r.s, i, pila, Dati.leo, bag, secca)
			for o in opz:
				if Dati.mazzo_di(pila[int(o["carta"])]["c"]) != "thruster":
					continue
				var v: float = float(o["netta"]) * 1.0 - float(o["consumo"]) * 1.2 - secca * 0.15
				if int(o["netta"]) < 2:
					v -= 10.0
				if v > mv:
					mv = v
					migliore = pila
	if migliore.is_empty():
		var out := []
		for k in base:
			out.append(carte[k])
		return out
	return migliore

## costruisce il razzo in LEO con le carte migliori per il bersaglio
static func _assembla(r: Regole, i: int, bers: int) -> Dictionary:
	if bers < 0:
		return {}
	var leo: Dictionary = r.pila(i, "leo")
	var razzo = r.pila(i, "razzo")
	if razzo != null and int(razzo["pos"]) != Dati.leo:
		return {}
	# cosa serve: robonauta con ISRU adatta, raffineria, propulsore
	var si: Dictionary = Dati.nodi[bers]["sito"]
	var idr := r.idratazione(i, bers)
	var tutte: Array = leo["carte"].duplicate()
	if razzo != null:
		tutte.append_array(razzo["carte"])
	var rob = null
	var raf = null
	var isru_crew := 9
	for c in tutte:
		var d := Dati.lato(c)
		var m := Dati.mazzo_di(c["c"])
		if c.get("crew", false):
			for x in d["isru"]:
				isru_crew = min(isru_crew, int(x[1]))
		if m == "robonaut" and d.get("isru") != null:
			if rob == null or int(d["isru"][1]) < int(Dati.lato(rob)["isru"][1]):
				rob = c
		if m == "refinery" and raf == null:
			raf = c
	if rob == null or raf == null:
		return {}
	if int(Dati.lato(rob)["isru"][1]) > idr and isru_crew > idr:
		return {}
	# carte da mettere nel razzo: la configurazione più leggera che funziona
	var vogliamo := configurazione(r, i, tutte)
	if vogliamo.is_empty():
		vogliamo = [rob, raf]
	# serve l'equipaggio? se nessun propulsore potrà atterrare
	var serve_crew: bool = int(si["sz"]) >= 3 or idr >= 4 or r.s["glorie"][int(Dati.nodi[bers]["z"])]["stato"] == "mappa"
	for c in tutte:
		if c.get("crew", false) and serve_crew:
			vogliamo.append(c)
	var da_spostare := []
	for c in vogliamo:
		if razzo == null or not c in razzo["carte"]:
			if c in leo["carte"]:
				da_spostare.append(int(c["u"]))
	if not da_spostare.is_empty():
		return {"t": "trasferisci", "da": "leo", "a": "razzo", "carte": da_spostare, "ft": 0}
	if razzo == null:
		return {}
	# carte superflue nel razzo: tornano in LEO (solo prima di fare il pieno)
	if r.carburante(i) == 0:
		var via := []
		for c in razzo["carte"]:
			if not c in vogliamo:
				via.append(int(c["u"]))
		if not via.is_empty() and via.size() < razzo["carte"].size():
			return {"t": "trasferisci", "da": "razzo", "a": "leo", "carte": via, "ft": 0}
	# carburante: accensioni stimate * consumo di crociera + atterraggio con l'equipaggio se serve + margine
	var serve := carburante_necessario(r, i, bers)
	if serve < 0:
		r.g(i)["ia_mem"]["esclusi"] = r.g(i)["ia_mem"].get("esclusi", []) + [bers]
		r.g(i)["ia_mem"]["bersaglio"] = -1
		return {}
	var ha := r.carburante(i)
	if ha < serve:
		var q := serbatoi_per(r, i, serve)
		var aqua := int(r.g(i)["aqua"])
		if q < 0:
			r.g(i)["ia_mem"]["esclusi"] = r.g(i)["ia_mem"].get("esclusi", []) + [bers]
			r.g(i)["ia_mem"]["bersaglio"] = -1
			return {}
		if q == 0 or float(razzo["bagnata"]) >= 32.0:
			return {}
		if aqua >= q:
			return {"t": "trasferisci", "da": "leo", "a": "razzo", "carte": [], "ft": q, "carburante": true}
		r.g(i)["ia_mem"]["aspetta"] = true
	else:
		r.g(i)["ia_mem"]["aspetta"] = false
	return {}

## passi di carburante necessari per raggiungere il bersaglio dalla posizione del razzo (-1 se impossibile)
static func carburante_necessario(r: Regole, i: int, bers: int) -> int:
	var razzo = r.pila(i, "razzo")
	if razzo == null:
		return -1
	var opz := r.opzioni_razzo(i)
	var crociera := 99.0
	var spinta_max := 0
	var cons_max := 0.0
	for o in opz:
		if int(o["netta"]) >= 1:
			crociera = min(crociera, float(o["consumo"]))
		if int(o["netta"]) > spinta_max:
			spinta_max = int(o["netta"])
			cons_max = float(o["consumo"])
	if crociera > 50.0:
		return -1
	var b := burns(int(razzo["pos"]), bers)
	if b > 40.0:
		return -1
	var sz: int = int(Dati.nodi[bers]["sito"]["sz"])
	var extra := 0.0
	var crociera_netta := 0
	for o in opz:
		if abs(float(o["consumo"]) - crociera) < 0.001:
			crociera_netta = max(crociera_netta, int(o["netta"]))
	if crociera_netta <= sz:
		if spinta_max <= sz:
			extra = 0.0   # serve aerofrenata o fabbrica: si tenta comunque
		else:
			extra = (cons_max - crociera) * min(2.0, b)
	return int(ceil((b + 1.0) * crociera + extra + 1.0))

## serbatoi da aggiungere al razzo per avere almeno 'passi' di carburante
static func serbatoi_per(r: Regole, i: int, passi: int) -> int:
	var razzo = r.pila(i, "razzo")
	var d := r.secca(razzo)
	var w := float(razzo["bagnata"])
	var q := 0
	while Dati.passi_carburante(w, d) < passi and w < 32.0 and q < 30:
		w = Dati.aggiungi_massa(w, 1)
		q += 1
	if Dati.passi_carburante(w, d) < passi:
		return -1
	return q

static func _movimento(r: Regole, i: int, bers: int) -> Dictionary:
	var razzo = r.pila(i, "razzo")
	var pos: int = int(razzo["pos"])
	if pos == bers:
		return {}
	var da_leo := pos == Dati.leo
	if da_leo:
		var serve := carburante_necessario(r, i, bers)
		if serve < 0 or r.carburante(i) < serve:
			return {}
	var opz := r.opzioni_razzo(i)
	if opz.is_empty():
		return {}
	var verso := Navigazione.distanze_verso(bers)
	var best := {}
	var bv := INF
	var cur_dist: float = verso.get(pos, 99.0)
	# solo le opzioni più promettenti: minimo consumo e massima spinta
	var scelte := {}
	var ic := -1
	var im := -1
	for oi in opz.size():
		var o: Dictionary = opz[oi]
		if int(o["netta"]) >= 1 and (ic < 0 or float(o["consumo"]) < float(opz[ic]["consumo"])):
			ic = oi
		if im < 0 or int(o["netta"]) > int(opz[im]["netta"]):
			im = oi
	if ic >= 0:
		scelte[ic] = true
	if im >= 0:
		scelte[im] = true
	var costo_finao := 3 if r.privilegio(i) == "finao3" else 4
	var ha_vela := false
	for c in razzo["carte"]:
		if Dati.lato(c).get("vela", false):
			ha_vela = true
	# dalla LEO si parte solo se il bersaglio si raggiunge in questo turno o con un buon margine di carburante
	if da_leo:
		var diretto := false
		for oi in opz.size():
			var dd := r.destinazioni(i, oi)
			if dd.has(bers) and int(dd[bers]["pericoli"]) * costo_finao <= int(r.g(i)["aqua"]):
				return {"t": "muovi", "opz": oi, "dest": bers, "finao": int(dd[bers]["pericoli"]) > 0}
		if r.carburante(i) < int(ceil(carburante_necessario(r, i, bers) * 1.1)):
			return {}
	for oi in scelte:
		var o: Dictionary = opz[oi]
		var dests := r.destinazioni(i, oi)
		for n in dests:
			var info: Dictionary = dests[n]
			var resto: float = verso.get(int(n), 99.0)
			if int(n) == bers:
				resto = -5.0
			if resto >= cur_dist and int(n) != bers:
				continue
			var per := int(info["pericoli"])
			var paga := int(r.g(i)["aqua"]) >= costo_finao * per
			if ha_vela and "aerofren" in str(info["via"]):
				continue
			var costo: float = resto * 3.0 + float(info["carb"]) * 0.35 + float(per) * (1.5 if paga else 12.0)
			# non restare senza carburante lontano da tutto
			var carb_resto := r.carburante(i) - int(info["carb"])
			if carb_resto < 0:
				continue
			if costo < bv:
				bv = costo
				best = {"t": "muovi", "opz": oi, "dest": int(n), "finao": per > 0 and paga}
	return best

static func razzo_pronto(r: Regole, i: int) -> bool:
	var razzo = r.pila(i, "razzo")
	if razzo == null or int(razzo["pos"]) != Dati.leo:
		return false
	var rob := false
	var raf := false
	for c in razzo["carte"]:
		var m := Dati.mazzo_di(c["c"])
		if m == "robonaut":
			rob = true
		if m == "refinery":
			raf = true
	return rob and raf

static func _carta_da_vendere(r: Regole, i: int) -> String:
	var p := r.g(i)
	var serve := supporto_mancante(r, i)
	var best := ""
	var bv := 999
	for id in p["mano"]:
		var m: String = Dati.carte[id]["mazzo"]
		if m == "radiator" and _domanda_therm(r, i) > _offerta_therm(r, i):
			continue
		var v := valore_carta(r, i, id)
		if v < bv:
			bv = v
			best = id
	return best

static func _domanda_therm(r: Regole, i: int) -> int:
	var d := 0
	for c in _carte_disponibili(r, i):
		var th := 0
		for gr in Navigazione.requisiti(c):
			if gr.size() == 1 and gr[0] == "T":
				th += 1
		d = max(d, th)
	return d

static func _offerta_therm(r: Regole, i: int) -> int:
	var o := 0
	for c in _carte_disponibili(r, i):
		if Dati.mazzo_di(c["c"]) == "radiator":
			o += Dati.therm_forniti(c)
	return o

static func _operazione_economica(r: Regole, i: int, bers: int) -> Dictionary:
	var p := r.g(i)
	# razzo pronto ma senza carburante: si risparmia
	if razzo_pronto(r, i) and bers >= 0:
		var serve := carburante_necessario(r, i, bers)
		var q := serbatoi_per(r, i, serve) if serve > 0 else 0
		if serve > r.carburante(i) and (q < 0 or q > int(p["aqua"]) + 6):
			# troppo carburante con questi propulsori: serve un propulsore migliore
			if not r.limite_accademico(i) and int(p["aqua"]) >= 2 and not r.s["mazzi"]["thruster"].is_empty():
				return {"t": "op_asta", "mazzo": "thruster", "offerta": 1}
		elif serve > r.carburante(i):
			var radiatori_mano := []
			for id in p["mano"]:
				if Dati.carte[id]["mazzo"] == "radiator" and _domanda_therm(r, i) > _offerta_therm(r, i):
					radiatori_mano.append({"id": id, "o": "l"})
			if not radiatori_mano.is_empty() and int(p["aqua"]) >= 2:
				return {"t": "op_lancio", "carte": radiatori_mano}
			var v := _carta_da_vendere(r, i)
			var inu := inutili(r, i)
			if not inu.is_empty():
				v = inu[0]
			if v != "":
				return {"t": "op_mercato", "id": v}
			# una carta presa a 0 all'asta si rivende a 3
			if not r.limite_accademico(i) and p["mano"].size() <= 2:
				var mz: String = Dati.MAZZI[(int(r.s["anno"]) + i) % Dati.MAZZI.size()]
				if not r.s["mazzi"][mz].is_empty():
					return {"t": "op_asta", "mazzo": mz, "offerta": 0}
			return {"t": "op_reddito"}
	var leo: Dictionary = r.pila(i, "leo")
	# lancia in LEO le carte utili della mano
	var da_lanciare := []
	var costo := 0
	var mazzi_leo := {}
	for c in leo["carte"]:
		mazzi_leo[Dati.mazzo_di(c["c"])] = true
	var razzo = r.pila(i, "razzo")
	if razzo != null:
		for c in razzo["carte"]:
			mazzi_leo[Dati.mazzo_di(c["c"])] = true
	var ordinati: Array = p["mano"].duplicate()
	ordinati.sort_custom(func(x, y): return valore_carta(r, i, x) > valore_carta(r, i, y))
	for id in ordinati:
		var c := {"c": id, "l": "w", "o": "l"}
		var m: String = Dati.carte[id]["mazzo"]
		if mazzi_leo.has(m) and m in ["robonaut", "refinery"]:
			continue
		var ms := Dati.massa(c)
		if costo + ms <= int(p["aqua"]) - 1:
			da_lanciare.append({"id": id, "o": "l"})
			costo += ms
			mazzi_leo[m] = true
	var tipi_tot := {}
	for c in _carte_disponibili(r, i):
		tipi_tot[Dati.mazzo_di(c["c"])] = true
	for id in p["mano"]:
		tipi_tot[Dati.carte[id]["mazzo"]] = true
	var pronto: bool = kit_completo(r, i)
	if pronto and (razzo == null or int(razzo["pos"]) == Dati.leo):
		# lancia tutto ciò che serve al kit (le carte inutili si vendono)
		var inu := inutili(r, i)
		var lancio := []
		var costo_l := 0
		for id in ordinati:
			if id in inu:
				continue
			var o_l := "h" if Dati.carte[id]["mazzo"] == "radiator" else "l"
			var ms := Dati.massa({"c": id, "l": "w", "o": o_l})
			if costo_l + ms <= int(p["aqua"]) - 1:
				lancio.append({"id": id, "o": o_l})
				costo_l += ms
		if not lancio.is_empty():
			return {"t": "op_lancio", "carte": lancio}
	# mano quasi piena e kit incompleto: in orbita le carte utili (la pila LEO non conta per il limite accademico)
	if p["mano"].size() >= 3 and not pronto and (razzo == null or int(razzo["pos"]) == Dati.leo):
		var inu3 := inutili(r, i)
		var lancio2 := []
		var costo2 := 0
		for id in ordinati:
			if id in inu3:
				continue
			var o2 := "h" if Dati.carte[id]["mazzo"] == "radiator" else "l"
			var ms2 := Dati.massa({"c": id, "l": "w", "o": o2})
			if costo2 + ms2 <= int(p["aqua"]) - 1:
				lancio2.append({"id": id, "o": o2})
				costo2 += ms2
		if not lancio2.is_empty():
			return {"t": "op_lancio", "carte": lancio2}
	# mano piena (limite accademico) e kit incompleto: via la carta che serve meno
	if r.limite_accademico(i) and not pronto:
		var base := kit(r, i)
		var ps := r.powersat(i)
		var p0 := prontezza(base, ps)
		var peggiore := ""
		var pv := INF
		for id in p["mano"]:
			var senza := []
			var tolto := false
			for c in base:
				if not tolto and c.get("u", 0) == -1 and c["c"] == id:
					tolto = true
					continue
				senza.append(c)
			var contributo := p0 - prontezza(senza, ps)
			if contributo < pv:
				pv = contributo
				peggiore = id
		if peggiore != "":
			return {"t": "op_mercato", "id": peggiore}
	# asta sul mazzo che rende il kit più pronto
	if not r.limite_accademico(i) and int(p["aqua"]) >= 2 and not pronto:
		var bm := ""
		var bg := 0.4
		for m in Dati.MAZZI:
			var gm := guadagno_mazzo(r, i, m)
			if gm > bg:
				bg = gm
				bm = m
		if bm != "":
			return {"t": "op_asta", "mazzo": bm, "offerta": min(1, int(p["aqua"]))}
		# niente di utile in cima ai mazzi: vendi una carta inutile, oppure prendi una carta a 0 per rivenderla a 3
		var inu2 := inutili(r, i)
		if not inu2.is_empty() and p["mano"].size() >= 2:
			return {"t": "op_mercato", "id": inu2[0]}
		if p["mano"].size() <= 2:
			var mz: String = Dati.MAZZI[(int(r.s["anno"]) + i) % Dati.MAZZI.size()]
			if not r.s["mazzi"][mz].is_empty():
				return {"t": "op_asta", "mazzo": mz, "offerta": 0}
	# asta per quello che manca
	var manca := ""
	var ha := {}
	for c in _carte_disponibili(r, i):
		ha[Dati.mazzo_di(c["c"])] = true
	for id in p["mano"]:
		ha[Dati.carte[id]["mazzo"]] = true
	for m in ["robonaut", "refinery", "thruster"]:
		if not ha.has(m):
			manca = m
			break
	if manca == "":
		manca = supporto_mancante(r, i)
	if manca != "" and not r.limite_accademico(i) and int(p["aqua"]) >= 2 and not r.s["mazzi"][manca].is_empty():
		return {"t": "op_asta", "mazzo": manca, "offerta": min(1, int(p["aqua"]))}
	# vendi una carta poco utile se servono soldi
	if int(p["aqua"]) < 3 and p["mano"].size() >= 2:
		var peggiore := _carta_da_vendere(r, i)
		if peggiore != "":
			return {"t": "op_mercato", "id": peggiore}
	return {"t": "op_reddito"}

## tipo di supporto che manca a robonauti/raffinerie/propulsori in LEO o nel razzo
static func supporto_mancante(r: Regole, i: int) -> String:
	var carte := _carte_disponibili(r, i)
	var tipi := {}
	for c in carte:
		var m := Dati.mazzo_di(c["c"])
		if m in ["generator", "reactor"]:
			tipi[m + Navigazione.fornisce(c)] = true
	for id in r.g(i)["mano"]:
		var m: String = Dati.carte[id]["mazzo"]
		if m in ["generator", "reactor"]:
			tipi[m + str(Dati.carte[id]["w"].get("sub", ""))] = true
	var domanda := 0
	var offerta := 0
	for c in carte:
		if Dati.mazzo_di(c["c"]) == "radiator":
			offerta += Dati.therm_forniti(c)
		elif Dati.mazzo_di(c["c"]) in ["robonaut", "refinery", "thruster", "generator", "reactor"]:
			var th := 0
			for gr in Navigazione.requisiti(c):
				if gr.size() == 1 and gr[0] == "T":
					th += 1
			domanda = max(domanda, th)
	var rad_in_mano := false
	for id in r.g(i)["mano"]:
		if Dati.carte[id]["mazzo"] == "radiator":
			rad_in_mano = true
	if domanda > offerta and not rad_in_mano:
		return "radiator"
	for c in carte:
		for gr in Navigazione.requisiti(c):
			if gr.size() == 1 and gr[0] == "T":
				continue
			var ok := false
			for sim in gr:
				for k in tipi:
					if sim in ["B", "P", "X"] and k.begins_with("reactor") and sim in k.substr(7):
						ok = true
					if sim in ["e", "p"] and k.begins_with("generator") and sim in k.substr(9):
						ok = true
			if not ok:
				return "reactor" if gr[0] in ["B", "P", "X"] else "generator"
	return ""

## offerta durante l'asta
static func offerta(r: Regole, i: int) -> Dictionary:
	var a: Dictionary = r.s["asta"]
	var id: String = a["carta"]
	var base := kit(r, i)
	var ps := r.powersat(i)
	var nuovo := base.duplicate()
	nuovo.append({"c": id, "l": "w", "o": "l", "u": -1})
	var g := prontezza(nuovo, ps) - prontezza(base, ps)
	var massimo := 0
	if g > 0.4:
		massimo = min(int(r.g(i)["aqua"]) - 2, int(round(1.0 + g)))
	var minimo := r.minimo_asta(i)
	if minimo <= massimo:
		return {"t": "offerta", "valore": minimo}
	return {"t": "passa"}
