class_name IA
extends RefCounted
## Giocatore del computer. Strategia dalla guida ufficiale (Appendice W1-W2: Marlett, Schiedler), dalla Player Aid
## di Geoff Speare e dai consigli dei giocatori esperti (Tao of Gaming, BoardGameGeek):
## - il primo robonauta determina la strategia; un piano di missione con la configurazione più leggera che funziona;
## - conta soprattutto il consumo per accensione: crociera efficiente, atterraggio con l'equipaggio;
## - accorciare il ciclo delle missioni: un solo lancio per missione, ricerca e rivendita per fare Aqua;
## - non partire in stagione rossa; probabilità di successo della prospezione (dimensione, buggy, raygun);
## - piano per le carte nere: robonauti e raffinerie prodotti nella fabbrica per la seconda missione.
## Altri principi:
## - parti presto con quello che hai, non aspettare la combinazione "perfetta";
## - scegli siti vicini, con idratazione adatta alla tua ISRU e dimensione che ti permetta di ripartire;
## - preferisci tipi spettrali senza fabbriche (prezzo di borsa e punti più alti);
## - porta un umano solo se serve (Gloria, atterraggi con molta spinta); paga il FINAO quando la missione vale;
## - con una fabbrica avviata, produci carte del suo tipo e vendile in LEO al prezzo di borsa.

const DESTINAZIONI_INIZIALI := ["Ceres", "Mars: north pole", "Flora", "Hertha", "Vesta", "Lutetia", "Deimos", "Phobos", "Eros", "Nereus"]

static var cache_dist := {}
static var in_simulazione := false   # durante la simulazione di un viaggio non valgono i controlli di partenza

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

## piano di missione: la configurazione minima (configurazione()) e se funziona davvero:
## robonauta e raffineria operativi nella pila e almeno una spinta netta ≥ 1 (propulsore o equipaggio)
static func piano(r: Regole, i: int, carte: Array) -> Dictionary:
	var conf := configurazione(r, i, carte)
	var ps := r.powersat(i)
	var rob := false
	var raf := false
	for j in conf.size():
		var c: Dictionary = conf[j]
		if c.get("crew", false):
			continue
		var m := Dati.mazzo_di(c["c"])
		if m == "robonaut" and Navigazione.operativa(conf, j, 2, ps):
			rob = true
		elif m == "refinery" and Navigazione.operativa(conf, j, 2, ps, 0, true):
			raf = true
	var pila: Array = conf.duplicate()
	for c in carte:
		if c.get("crew", false) and not c in pila:
			pila.append(c)
	var secca := 0
	for c in pila:
		secca += Dati.massa(c)
	secca = max(1, secca)
	var spinta := false
	for o in Navigazione.opzioni_spinta(r.s, i, pila, Dati.leo, Dati.aggiungi_massa(float(secca), 8), secca):
		# serve spinta per atterrare almeno sui siti piccoli (spinta netta oltre la taglia del sito)
		if int(o["netta"]) >= 1:
			spinta = true
	return {"carte": conf, "completo": rob and raf and spinta}

static func kit_completo(r: Regole, i: int, solo_orbita := false) -> bool:
	var carte := kit(r, i) if not solo_orbita else _carte_disponibili(r, i)
	return bool(piano(r, i, carte)["completo"])


## consumo di crociera della configurazione che si costruirebbe con queste carte
static func crociera_di(r: Regole, i: int, carte: Array) -> float:
	var conf := configurazione(r, i, carte)
	var secca := 0
	for c in conf:
		secca += Dati.massa(c)
	secca = max(1, secca)
	var cr := 99.0
	for o in Navigazione.opzioni_spinta(r.s, i, conf, Dati.leo, Dati.aggiungi_massa(float(secca), 8), secca):
		if int(o["netta"]) >= 1:
			cr = min(cr, float(o["consumo"]))
	return cr

## guadagno di prontezza comprando la prima carta di un mazzo (con i supporti in omaggio)
static func guadagno_mazzo(r: Regole, i: int, m: String) -> float:
	if r.s["mazzi"][m].is_empty():
		return 0.0
	return guadagno_carta(r, i, r.s["mazzi"][m][0])

## quanto una carta (lato bianco) migliora il kit, con i bonus della guida strategica
static func guadagno_carta(r: Regole, i: int, id: String) -> float:
	var m := Dati.mazzo_di(id)
	var base := kit(r, i)
	var ps := r.powersat(i)
	var p0 := prontezza(base, ps)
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
	# un propulsore più efficiente vale molto (guida: conta soprattutto il consumo per accensione)
	if m == "thruster" and g <= 0.01:
		var c0 := crociera_di(r, i, base)
		var c1 := crociera_di(r, i, nuovo)
		if c1 < c0 - 0.01:
			g += min(3.0, (c0 - c1) * 0.6)
	# senza robonauta non si fa nulla (guida W2: il primo robonauta decide la strategia)
	var n_rob := 0
	var n_thr := 0
	for c in base:
		var mz := Dati.mazzo_di(c["c"])
		if mz == "robonaut":
			n_rob += 1
		elif mz == "thruster":
			n_thr += 1
	if n_rob == 0:
		if m == "robonaut":
			g += 3.0
		elif m == "thruster" and n_thr >= 1:
			g = min(g, 0.5)
	# a parità, carte leggere
	g -= Dati.massa({"c": id, "l": "w", "o": "l"}) * 0.05
	return g

## carte della mano che non servono al kit (si possono vendere)
static func inutili(r: Regole, i: int) -> Array:
	var pk := piano(r, i, kit(r, i))
	if pk["completo"]:
		var dentro := {}
		for c in pk["carte"]:
			if int(c.get("u", 0)) == -1:
				dentro[c["c"]] = true
		var fuori := []
		for id in r.g(i)["mano"]:
			if not dentro.has(id):
				fuori.append(id)
		return fuori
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


## ---------------------------------------------------------------- pianificatore turno per turno
## Simula il viaggio del razzo verso il bersaglio su una copia della partita, con il motore delle regole vero:
## ogni turno sceglie la mossa come farebbe l'IA, la esegue (percorsi, piroette, sorvoli, aerofrenate, atterraggi,
## consumo), poi avanza la stagione del ciclo solare. Si ferma all'arrivo, se il razzo è perso o bloccato.
## serbatoi: acqua da caricare in LEO prima di partire (pagata con Aqua di prova).
## Ritorna {ok, turni, carb_usato, carb_rimasto, prima: prima mossa}.
static var prof_sim := {}
static var conta_sim := 0
static var tempo_sim := 0
static func simula_viaggio(r: Regole, i: int, bers: int, serbatoi := 0, max_turni := 10) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var es := _simula_viaggio(r, i, bers, serbatoi, max_turni)
	conta_sim += 1
	tempo_sim += Time.get_ticks_usec() - t0
	if OS.has_environment("PROF"):
		var st := get_stack()
		var k := "%s:%d ok=%s" % [st[1]["function"], st[1]["line"], es["ok"]] if st.size() > 1 else "?"
		var v: Array = prof_sim.get(k, [0, 0])
		prof_sim[k] = [v[0] + 1, v[1] + Time.get_ticks_usec() - t0]
	return es

static func _simula_viaggio(r: Regole, i: int, bers: int, serbatoi := 0, max_turni := 10) -> Dictionary:
	var c := Regole.new(r.s.duplicate(true))
	c.s["corrente"] = i
	c.s["fase"] = "turno"
	c.s["asta"] = {}
	c._nuovo_turno()
	var g := c.g(i)
	g["aqua"] = 999
	g["ia_mem"] = {"bersaglio": bers}
	var raz = c.pila(i, "razzo")
	var esito := {"ok": false, "turni": 0, "carb_usato": 0, "carb_rimasto": 0, "prima": {}}
	if raz == null:
		return esito
	if serbatoi > 0:
		if int(raz["pos"]) != Dati.leo:
			return esito
		if c.applica({"t": "trasferisci", "da": "leo", "a": "razzo", "carte": [], "ft": serbatoi, "carburante": true}, i) != "":
			return esito
	var carb0 := c.carburante(i)
	var vecchio := in_simulazione
	in_simulazione = true
	for turno in max_turni:
		raz = c.pila(i, "razzo")
		if raz == null:
			break
		if int(raz["pos"]) == bers:
			esito["ok"] = true
			esito["turni"] = turno
			break
		var a := _movimento(c, i, bers)
		if a.is_empty():
			break
		a["finao"] = true
		if turno == 0:
			esito["prima"] = a
		if c.applica(a, i) != "":
			break
		raz = c.pila(i, "razzo")
		if raz != null and int(raz["pos"]) == bers:
			esito["ok"] = true
			esito["turni"] = turno + 1
			break
		# turno successivo: avanza il ciclo solare (senza eventi né altri giocatori)
		c.s["sole"] = (int(c.s["sole"]) + 1) % 12
		c._nuovo_turno()
	in_simulazione = vecchio
	raz = c.pila(i, "razzo")
	if raz != null:
		esito["carb_rimasto"] = c.carburante(i)
		esito["carb_usato"] = carb0 - c.carburante(i)
	else:
		esito["ok"] = false
	return esito

## firma del razzo (carte e posizione): il piano di viaggio si ricalcola solo se cambia
static func firma_razzo(r: Regole, i: int) -> String:
	var raz = r.pila(i, "razzo")
	if raz == null:
		return ""
	var u := []
	for c in raz["carte"]:
		u.append(int(c["u"]))
	u.sort()
	return "%d|%s|%s|%.1f" % [int(raz["pos"]), str(u), r.stagione(), float(raz["bagnata"])]

## il razzo assemblato in LEO ci arriva davvero, a serbatoi pieni? (un viaggio simulato, ricordato per configurazione)
static func fattibile(r: Regole, i: int, bers: int) -> bool:
	var raz = r.pila(i, "razzo")
	if raz == null or int(raz["pos"]) != Dati.leo:
		return false
	var mem: Dictionary = r.g(i)["ia_mem"]
	var uu := []
	for c in raz["carte"]:
		uu.append(int(c["u"]))
	uu.sort()
	var firma := "%s|%.1f|%s" % [str(uu), float(raz["bagnata"]), r.stagione()]
	if str(mem.get("fatt_firma", "")) != firma:
		mem["fatt_firma"] = firma
		mem["fatt"] = {}
	var fatt: Dictionary = mem["fatt"]
	var kk := str(bers)
	if fatt.has(kk):
		return bool(fatt[kk])
	# a serbatoi pieni il razzo pesa di più e spinge meno: si usa la ricerca dei serbatoi minimi
	var ok: bool = serbatoi_minimi(r, i, bers) >= 0
	fatt[kk] = ok
	return ok

## la meta migliore fra quelle che il razzo assemblato raggiunge davvero (-1 se nessuna)
static func scegli_fattibile(r: Regole, i: int, preferita := -1) -> int:
	if preferita >= 0 and _bersaglio_valido(r, i, preferita) and fattibile(r, i, preferita):
		return preferita
	var provati := {}
	var quanti := 0
	for largo in [1.0, 1.6]:
		var lista := []
		_scegli_bersaglio(r, i, largo, lista)
		lista.sort_custom(func(x, y): return x[0] > y[0])
		for e in lista:
			var n: int = int(e[1])
			if provati.has(n):
				continue
			provati[n] = true
			# le mete già verificate per questa configurazione non costano nulla: il limite vale per le nuove,
			# così di turno in turno si esplora tutta la lista senza bloccare il gioco
			var mem: Dictionary = r.g(i)["ia_mem"]
			if not mem.get("fatt", {}).has(str(n)):
				quanti += 1
			if fattibile(r, i, n):
				return n
			if quanti >= 6:
				return -1
	return -1

## serbatoi minimi da caricare in LEO perché il viaggio riesca davvero (-1 se nemmeno col pieno)
static func serbatoi_minimi(r: Regole, i: int, bers: int) -> int:
	var raz = r.pila(i, "razzo")
	if raz == null:
		return -1
	var mem: Dictionary = r.g(i)["ia_mem"]
	var uu := []
	for c in raz["carte"]:
		uu.append(int(c["u"]))
	uu.sort()
	var base := str(uu)
	if str(mem.get("sm_base", "")) != base or mem.get("sm", {}).size() > 80:
		mem["sm_base"] = base
		mem["sm"] = {}
	var sm: Dictionary = mem["sm"]
	var chiave := "%d|%.1f|%d|%d|%s" % [int(raz["pos"]), float(raz["bagnata"]), bers, r.carburante(i), r.stagione()]
	if sm.has(chiave):
		return int(sm[chiave])
	var q := -1
	# il viaggio riesce già con il carburante a bordo?
	if r.carburante(i) > 0 and simula_viaggio(r, i, bers, 0, 10)["ok"]:
		q = 0
	else:
		# ricerca: stima iniziale, poi a salti finché riesce, poi si stringe
		var stima: int = max(1, serbatoi_per(r, i, carburante_necessario(r, i, bers)))
		var spazio := 0
		var b := float(raz["bagnata"])
		while b < 32.0 and spazio < 40:
			b = Dati.aggiungi_massa(b, 1)
			spazio += 1
		# tentativi crescenti (stima, poi raddoppi), sempre fino al pieno
		var prove := []
		var x: int = clamp(stima, 1, spazio)
		while x < spazio and prove.size() < 4:
			prove.append(x)
			x = min(spazio, max(x + 3, x * 2))
		prove.append(spazio)
		var ok_q := -1
		var fallito := 0
		for pv in prove:
			if simula_viaggio(r, i, bers, pv, 10)["ok"]:
				ok_q = pv
				break
			fallito = pv
		if ok_q > 0 and ok_q - fallito > 2:
			# ricerca binaria fra l'ultimo fallimento e il primo successo
			var lo := fallito
			var hi := ok_q
			while hi - lo > 2:
				var mid := (lo + hi) / 2
				if simula_viaggio(r, i, bers, mid, 10)["ok"]:
					hi = mid
				else:
					lo = mid
			ok_q = hi
		if ok_q > 0:
			q = ok_q + 1   # un serbatoio di margine per i dadi
			q = min(q, spazio)
	sm[chiave] = q
	return q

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
	# le mete scartate tornano buone dopo tre anni (il razzo, il carburante e la stagione cambiano)
	var firma_c := str(_carte_disponibili(r, i).map(func(c): return int(c["u"])))
	if firma_c != str(mem.get("esclusi_firma", "")):
		# carte nuove in orbita o sul razzo: le mete scartate vanno rivalutate
		mem["esclusi"] = []
		mem["esclusi_firma"] = firma_c
		mem["esclusi_anno"] = int(s["anno"])
	elif int(mem.get("bersaglio", -1)) < 0 and int(s["anno"]) - int(mem.get("esclusi_anno", 0)) >= 4:
		mem["esclusi"] = []
		mem["esclusi_anno"] = int(s["anno"])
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
	# 3b) razzo sul bersaglio ma nessuna operazione possibile (ISRU insufficiente, robonauta guasto...): altro bersaglio
	var rz = r.pila(i, "razzo")
	if rz != null and bers >= 0 and int(rz["pos"]) == bers and not t["op"]:
		var st := r.sito_info(bers)
		var utile := false
		if int(st["claim"]) < 0 and not st["bust"]:
			for pf in r.piattaforme(i, "razzo"):
				if bers in r.siti_prospettabili(i, "razzo", pf):
					utile = true
		elif int(st["claim"]) == i and not st["fab"]:
			utile = r.applica_prova({"t": "op_industria", "pila": "razzo"})
		if not utile:
			mem["esclusi"] = mem.get("esclusi", []) + [bers]
			mem["bersaglio"] = scegli_bersaglio(r, i)
			bers = int(mem["bersaglio"])
	# 3c) razzo su una mia fabbrica: le carte degli avamposti lì passano nel razzo; senza piano il razzo resta come avamposto
	if rz != null and int(rz["pos"]) != Dati.leo and r.sito_info(int(rz["pos"]))["fab"] and int(r.sito_info(int(rz["pos"]))["claim"]) == i:
		var qui: int = int(rz["pos"])
		for k in ["av1", "av2"]:
			var av = r.pila(i, k)
			if av == null or int(av["pos"]) != qui:
				continue
			var prendi := []
			for c in av["carte"]:
				if not c.get("crew", false) and Dati.mazzo_di(c["c"]) in ["robonaut", "refinery", "thruster", "generator", "reactor"]:
					prendi.append(int(c["u"]))
			if not prendi.is_empty():
				return {"t": "trasferisci", "da": k, "a": "razzo", "carte": prendi, "ft": 0}
	# 3d) missione finita (fabbrica fatta, niente più robonauta/raffineria a bordo): il razzo torna in LEO
	# con il suo propulsore, fa la parata se porta una Gloria e riparte con il kit nuovo
	a = _rientro(r, i)
	if not a.is_empty():
		return a
	# 4) assemblaggio del razzo in LEO
	if not t["mosso"]:
		a = _assembla(r, i, bers)
		if not a.is_empty():
			return a
	# 5) movimento (in volo guidato dal pianificatore turno per turno)
	if not t["mosso"] and r.pila(i, "razzo") != null and bers >= 0 and int(r.pila(i, "razzo")["pos"]) != Dati.leo and int(r.pila(i, "razzo")["pos"]) != bers:
		var sim := simula_viaggio(r, i, bers, 0, 8)
		if sim["ok"] and not sim["prima"].is_empty():
			return sim["prima"]
		var sosta := _sosta_rifornimento(r, i)
		if not sosta.is_empty():
			return sosta
	if not t["mosso"] and r.pila(i, "razzo") != null and bers >= 0:
		a = _movimento(r, i, bers)
		if not a.is_empty():
			return a
		t["mosso"] = true
		var raz = r.pila(i, "razzo")
		if raz != null and int(raz["pos"]) != Dati.leo and not Dati.nodi[int(raz["pos"])].has("sito"):
			mem["fermo"] = int(mem.get("fermo", 0)) + 1
			if int(mem["fermo"]) >= 4:
				mem["fermo"] = 0
				mem["esclusi"] = mem.get("esclusi", []) + [bers]
				mem["bersaglio"] = -1
				# rimasto a secco nello spazio: il razzo diventa un relitto (avamposto) e si prepara una nuova missione
				var prof_r := profilo_spinta(r, i)
				if r.carburante(i) < int(ceil(float(prof_r["crociera"]))) and (r.pila(i, "av1") == null or r.pila(i, "av2") == null):
					return {"t": "in_avamposto"}
		elif raz != null and int(raz["pos"]) != Dati.leo and r.carburante(i) < int(ceil(float(profilo_spinta(r, i)["crociera"]))):
			# a secco su un sito dove non ci si rifornisce: dopo quattro turni il razzo resta lì come avamposto
			mem["fermo"] = int(mem.get("fermo", 0)) + 1
			if int(mem["fermo"]) >= 4 and (r.pila(i, "av1") == null or r.pila(i, "av2") == null):
				mem["fermo"] = 0
				mem["bersaglio"] = -1
				return {"t": "in_avamposto"}
		elif raz != null and int(raz["pos"]) == Dati.leo and r.carburante(i) >= carburante_necessario(r, i, bers) and bool(piano(r, i, raz["carte"])["completo"]) and r.stagione() != "rosso":
			# pronto a partire ma il bersaglio non si raggiunge: se ne sceglie un altro
			mem["fermo_leo"] = int(mem.get("fermo_leo", 0)) + 1
			if int(mem["fermo_leo"]) >= 2:
				mem["fermo_leo"] = 0
				mem["esclusi"] = mem.get("esclusi", []) + [bers]
				mem["bersaglio"] = -1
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


## spinta netta massima e consumo di crociera del razzo (o del razzo che si costruirebbe con il kit, equipaggio compreso)
static func profilo_spinta(r: Regole, i: int) -> Dictionary:
	var pila := []
	var pos := Dati.leo
	var raz = r.pila(i, "razzo")
	var bag := 0.0
	if raz != null and int(raz["pos"]) != Dati.leo:
		pila = raz["carte"]
		pos = int(raz["pos"])
		bag = float(raz["bagnata"])
	else:
		pila = configurazione(r, i, _carte_disponibili(r, i) if kit_completo(r, i, true) else kit(r, i)).duplicate()
		for c in r.pila(i, "leo")["carte"]:
			if c.get("crew", false):
				pila.append(c)
		if raz != null:
			for c in raz["carte"]:
				if c.get("crew", false):
					pila.append(c)
	var secca := 0
	for c in pila:
		secca += Dati.massa(c)
	secca = max(1, secca)
	if bag <= 0.0:
		bag = Dati.aggiungi_massa(float(secca), 8)
	var opz := Navigazione.opzioni_spinta(r.s, i, pila, pos, bag, secca)
	var mx := 0
	var cr := 99.0
	for o in opz:
		mx = max(mx, int(o["netta"]))
		if int(o["netta"]) >= 1:
			cr = min(cr, float(o["consumo"]))
	return {"max": mx, "crociera": cr}

static func scegli_bersaglio(r: Regole, i: int) -> int:
	var n := _scegli_bersaglio(r, i, 1.0)
	if n < 0:
		n = _scegli_bersaglio(r, i, 1.6)
	return n

static func _scegli_bersaglio(r: Regole, i: int, largo: float, lista = null) -> int:
	# ISRU dei robonauti che funzionano davvero (con i supporti posseduti)
	var isru := 9
	var ha_buggy := false
	var ha_raygun := false
	var k := kit(r, i)
	for j in k.size():
		var c: Dictionary = k[j]
		if c.get("crew", false):
			for x in Dati.lato(c)["isru"]:
				isru = min(isru, int(x[1]))
		elif Dati.mazzo_di(c["c"]) == "robonaut" and Navigazione.operativa(k, j, 2, r.powersat(i)):
			isru = min(isru, int(Dati.lato(c)["isru"][1]))
			var tp := str(Dati.lato(c)["isru"][0])
			if "buggy" in tp:
				ha_buggy = true
			if "raygun" in tp:
				ha_raygun = true
	var best := -1
	var bv := -999.0
	var pos := Dati.leo
	var razzo = r.pila(i, "razzo")
	if razzo != null:
		pos = int(razzo["pos"])
	var dist := distanze(pos)
	var prof := profilo_spinta(r, i)
	if int(prof["max"]) < 1:
		return -1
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
		if b > 9.0 * largo or turni > 8 * largo:
			continue
		# atterraggio: serve spinta maggiore della dimensione (o un'aerofrenata sui siti con atmosfera)
		if int(si["sz"]) >= int(prof["max"]) and not si.get("atm", false):
			continue
		# carburante: siti lontani con un propulsore assetato sono missioni impossibili
		if float(prof["crociera"]) < 50.0 and b * float(prof["crociera"]) > 26.0 * largo:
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
			v += 3.0   # già mio: va industrializzato (serve un razzo con robonauta e raffineria)
		# probabilità di successo della prospezione (dado ≤ dimensione; 6+ automatico; buggy = un nuovo tiro)
		var pr: float = 1.0 if int(si["sz"]) >= 6 else float(si["sz"]) / 6.0
		if ha_buggy:
			pr = 1.0 - (1.0 - pr) * (1.0 - pr)
		if ha_raygun and not si.get("atm", false):
			var vicini := 0
			for m in Navigazione.adiacenti_raygun(n):
				if Dati.nodi[int(m)].has("sito") and _bersaglio_valido(r, i, int(m)) and r.idratazione(i, int(m)) >= isru:
					vicini += 1
			pr = 1.0 - (1.0 - pr) * pow(0.6, vicini)
		v *= pr
		# idratazione oltre la ISRU: rifornimento sul posto
		if idr > isru:
			v += 0.6 * (idr - isru)
		var score := v / (1.0 + b * 0.9 + turni * 0.5)
		if lista != null:
			lista.append([score, n])
		if score > bv:
			bv = score
			best = n
	return best

## Missione finita: si torna in LEO riusando il propulsore (rifornimento gratuito alla fabbrica).
## Se il razzo non può muoversi resta sul posto come avamposto e si riparte da zero dalla Terra.
static func _rientro(r: Regole, i: int) -> Dictionary:
	var t: Dictionary = r.s["turno"]
	var mem: Dictionary = r.g(i)["ia_mem"]
	var rz = r.pila(i, "razzo")
	if rz == null or int(rz["pos"]) == Dati.leo:
		mem["rientro"] = false
		mem["rientro_fallito"] = 0
		mem["rientro_rinuncia"] = false
		return {}
	var n := int(rz["pos"])
	if not bool(mem.get("rientro", false)):
		if bool(mem.get("rientro_rinuncia", false)):
			return {}
		if not Dati.nodi[n].has("sito") or bool(piano(r, i, rz["carte"])["completo"]):
			return {}
		var st := r.sito_info(n)
		# qui c'è ancora da fare: un mio claim da industrializzare, o un sito da prospettare
		if int(st["claim"]) == i and not st["fab"] and not t["op"] and r.applica_prova({"t": "op_industria", "pila": "razzo"}):
			return {}
		if int(st["claim"]) < 0 and not st["bust"] and not t["op"]:
			for pf in r.piattaforme(i, "razzo"):
				if n in r.siti_prospettabili(i, "razzo", pf):
					return {}
		mem["rientro"] = true
		mem["rientro_fallito"] = 0
		mem["bersaglio"] = -1
	if t["mosso"]:
		return {}
	var libero: bool = r.pila(i, "av1") == null or r.pila(i, "av2") == null
	if int(profilo_spinta(r, i)["max"]) < 1:
		mem["rientro"] = false
		return {"t": "in_avamposto"} if libero else {}
	# alla propria fabbrica: pieno gratuito e, sui siti con atmosfera, serbatoi sul posto per il razzoplano
	if Dati.nodi[n].has("sito"):
		var st2 := r.sito_info(n)
		if st2["fab"] and int(st2["claim"]) == i:
			var prof := profilo_spinta(r, i)
			var lontano: float = float(Navigazione.distanze_verso(Dati.leo).get(n, 6.0))
			var serve: int = int(ceil((lontano + 1.0) * float(prof["crociera"]))) + 1
			var rif := {}
			if r.carburante(i) < serve and float(rz["bagnata"]) < 31.0:
				rif = {"t": "op_rifornimento", "pila": "razzo", "tipo": "fabbrica", "dest": "razzo", "carburante": true}
			elif bool(Dati.nodi[n]["sito"].get("atm", false)) and int(prof["max"]) <= int(Dati.nodi[n]["sito"]["sz"]) and r.ft_sul_sito(i, n) < r.costo_razzoplano(i):
				var chiave := ""
				for k in ["av1", "av2"]:
					var av = r.pila(i, k)
					if av != null and int(av["pos"]) == n:
						chiave = k
				if chiave == "":
					for k in ["av1", "av2"]:
						if r.pila(i, k) == null:
							chiave = k
							break
				if chiave != "":
					rif = {"t": "op_rifornimento", "pila": "razzo", "tipo": "fabbrica", "dest": chiave, "carburante": false}
			if not rif.is_empty():
				if t["op"]:
					t["mosso"] = true   # si continua al prossimo turno
					return {}
				if r.applica_prova(rif):
					return rif
	var sim := simula_viaggio(r, i, Dati.leo, 0, 10)
	if sim["ok"] and not sim["prima"].is_empty():
		return sim["prima"]
	if int(mem.get("rientro_anno", -1)) != int(r.s["anno"]):
		mem["rientro_anno"] = int(r.s["anno"])
		mem["rientro_fallito"] = int(mem.get("rientro_fallito", 0)) + 1
	if int(mem["rientro_fallito"]) >= 3:
		mem["rientro"] = false
		mem["rientro_fallito"] = 0
		mem["rientro_rinuncia"] = true
		# prima l'eventuale colonia (l'equipaggio torna in LEO), poi il razzo resta come avamposto
		var col := _colonia(r, i)
		if not col.is_empty():
			return col
		if libero:
			return {"t": "in_avamposto"}
	t["mosso"] = true
	return {}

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
					# la colonia è un'azione gratuita e l'equipaggio torna subito in LEO: si fonda appena possibile.
					# Unica eccezione: una Gloria di valore (3 o più) da portare prima in parata
					if int(c.get("g", -1)) >= 0 and Dati.GLORIA_ALTA[int(c["g"])] >= 3 and k == "razzo":
						continue
					# se il razzo vola solo grazie all'equipaggio, prima si prova a riportarlo a casa intero
					# (propulsore salvo e parata); la colonia si fonda se il rientro non riesce
					if k == "razzo" and not bool(r.g(i)["ia_mem"].get("rientro_rinuncia", false)):
						var senza := []
						var massa_s := 0
						for x in pl["carte"]:
							if x != c:
								senza.append(x)
								massa_s += Dati.massa(x)
						var vola_senza := false
						if not senza.is_empty():
							for o in Navigazione.opzioni_spinta(r.s, i, senza, n, float(pl["bagnata"]), max(1, massa_s)):
								if int(o["netta"]) >= 1:
									vola_senza = true
						if not vola_senza and senza.size() >= 1 and int(profilo_spinta(r, i)["max"]) >= 1:
							var utile := false
							for x in senza:
								if Dati.mazzo_di(x["c"]) == "thruster":
									utile = true
							if utile and Dati.GLORIA_ALTA[int(Dati.nodi[n]["z"])] >= 3 and int(c.get("g", -1)) >= 0:
								continue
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
	# produzione nelle fabbriche (prima robonauti e raffinerie: la seconda missione parte dalla fabbrica)
	var ordine_mano: Array = r.g(i)["mano"].duplicate()
	var pri := {"robonaut": 0, "refinery": 1, "thruster": 2}
	ordine_mano.sort_custom(func(x, y): return pri.get(Dati.carte[x]["mazzo"], 5) < pri.get(Dati.carte[y]["mazzo"], 5))
	for n in r.fabbriche_di(i):
		var sp: String = Dati.nodi[n]["sito"]["sp"]
		var rz_f = r.pila(i, "razzo")
		if bool(r.g(i)["ia_mem"].get("rientro", false)):
			break   # si torna a casa: ogni carta in più pesa sul decollo
		for id in ordine_mano:
			if Dati.carte[id]["b"].get("spec", "") == sp and rz_f != null and int(rz_f["pos"]) == n and Dati.carte[id]["mazzo"] in ["robonaut", "refinery", "thruster"]:
				return {"t": "op_produzione", "id": id, "sito": n, "o": "l", "pila": "razzo"}
		# produrre per vendere non conviene: quattro operazioni per 5 Aqua, mentre la carta bianca
		# si vende subito per 3. Meglio usare le operazioni per la missione successiva.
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
			return {"t": "op_consegna", "carta": nere[0]["u"], "pila": k}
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
				if int(o["netta"]) < 1:
					continue
				var v: float = float(o["netta"]) * 1.0 - float(o["consumo"]) * 1.2 - secca * 0.15
				if int(o["netta"]) < 2:
					v -= 10.0
				if Dati.lato(pila[int(o["carta"])]).get("vela", false):
					v -= 6.0
				if v > mv:
					mv = v
					migliore = pila
	if migliore.is_empty():
		# nessun propulsore: vola l'equipaggio
		var out := []
		for k in base:
			out.append(carte[k])
		for c in carte:
			if c.get("crew", false) and not c in out:
				out.append(c)
		return out
	return migliore

## costruisce il razzo in LEO con le carte migliori per il bersaglio
static func _assembla(r: Regole, i: int, bers: int) -> Dictionary:
	if bers < 0 or not kit_completo(r, i, true):
		return {}
	var leo: Dictionary = r.pila(i, "leo")
	var razzo = r.pila(i, "razzo")
	if razzo != null and int(razzo["pos"]) != Dati.leo:
		return {}
	var si: Dictionary = Dati.nodi[bers]["sito"]
	var tutte: Array = leo["carte"].duplicate()
	if razzo != null:
		tutte.append_array(razzo["carte"])
	# la configurazione più leggera che funziona; l'equipaggio se serve (atterraggio, Gloria) o se non c'è propulsore
	tutte.sort_custom(func(a, b): return int(a["u"]) < int(b["u"]))
	# la configurazione scelta si ricorda finché le carte disponibili non cambiano (niente andirivieni LEO/razzo)
	var mem0: Dictionary = r.g(i)["ia_mem"]
	var firma_t := str(tutte.map(func(c): return int(c["u"])))
	var vogliamo := []
	if mem0.get("config_firma", "") == firma_t:
		var uids: Array = mem0.get("config_uids", [])
		for c in tutte:
			if int(c["u"]) in uids:
				vogliamo.append(c)
	else:
		vogliamo = configurazione(r, i, tutte)
		mem0["config_firma"] = firma_t
		mem0["config_uids"] = vogliamo.map(func(c): return int(c["u"]))
	var serve_crew: bool = int(si["sz"]) >= 3 or r.s["glorie"][int(Dati.nodi[bers]["z"])]["stato"] == "mappa"
	for c in tutte:
		if c.get("crew", false) and serve_crew and not c in vogliamo:
			vogliamo.append(c)
	var da_spostare := []
	for c in vogliamo:
		if c in leo["carte"]:
			da_spostare.append(int(c["u"]))
	if not da_spostare.is_empty():
		return {"t": "trasferisci", "da": "leo", "a": "razzo", "carte": da_spostare, "ft": 0}
	if razzo == null:
		return {}
	var via := []
	for c in razzo["carte"]:
		if not c in vogliamo and Dati.mazzo_di(c["c"]) != "radiator" and not c.get("crew", false):
			via.append(int(c["u"]))
	if not via.is_empty() and via.size() < razzo["carte"].size():
		return {"t": "trasferisci", "da": "razzo", "a": "leo", "carte": via, "ft": 0}
	# carburante: quanto ne serve lo dice il pianificatore (viaggio simulato turno per turno)
	var mem: Dictionary = r.g(i)["ia_mem"]
	# la meta deve essere raggiungibile davvero (viaggio simulato a serbatoi pieni): fra le candidate
	# in ordine di valore si prende la prima che il razzo raggiunge
	var bers_f := scegli_fattibile(r, i, bers)
	if bers_f < 0:
		mem["bersaglio"] = -1
		mem["nessuna_meta"] = firma_razzo(r, i)
		return {}
	bers = bers_f
	mem["bersaglio"] = bers
	var q := serbatoi_minimi(r, i, bers)
	if q < 0:
		mem["bersaglio"] = -1
		return {}
	var aq := int(r.g(i)["aqua"])
	if q > aq and int(mem.get("alt_anno", -1)) != int(r.s["anno"]):
		# troppi Aqua per questo bersaglio: si cerca (una volta l'anno) una meta più vicina alla portata
		mem["alt_anno"] = int(r.s["anno"])
		var escl_orig: Array = mem.get("esclusi", []).duplicate()
		var prova := bers
		for k in 3:
			mem["esclusi"] = mem.get("esclusi", []) + [prova]
			prova = scegli_bersaglio(r, i)
			if prova < 0:
				break
			var q2 := serbatoi_minimi(r, i, prova)
			if q2 >= 0 and q2 <= aq:
				bers = prova
				q = q2
				break
		mem["esclusi"] = escl_orig
		mem["bersaglio"] = bers
	if q > 0 and float(razzo["bagnata"]) < 32.0 and int(r.g(i)["aqua"]) >= q:
		return {"t": "trasferisci", "da": "leo", "a": "razzo", "carte": [], "ft": q, "carburante": true}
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
	return int(ceil((b + 1.5) * crociera + extra + 2.0))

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
	var opz := r.opzioni_razzo(i)
	if opz.is_empty():
		return {}
	var carb := r.carburante(i)
	var aqua := int(r.g(i)["aqua"])
	var costo_finao := 3 if r.privilegio(i) == "finao3" else 4
	var ha_vela := false
	for c in razzo["carte"]:
		if Dati.lato(c).get("vela", false):
			ha_vela = true
	var crociera := 99.0
	for o in opz:
		if int(o["netta"]) >= 1:
			crociera = min(crociera, float(o["consumo"]))
	if crociera > 50.0:
		return {}
	if pos == Dati.leo and not in_simulazione and not bool(piano(r, i, razzo["carte"])["completo"]):
		return {}
	# 1) il bersaglio si raggiunge in questo turno con qualche propulsore (anche l'equipaggio per atterrare):
	#    si sceglie quello che consuma meno (guida ufficiale: crociera efficiente, atterraggio con l'equipaggio)
	var best := {}
	var bv := INF
	var dest_cache := {}
	# opzioni da valutare: crociera (consumo minimo) e spinta massima (atterraggi); tutte solo fuori simulazione
	var da_valutare := []
	var ic := -1
	var im := -1
	for oi in opz.size():
		if int(opz[oi]["netta"]) >= 1 and (ic < 0 or float(opz[oi]["consumo"]) < float(opz[ic]["consumo"])):
			ic = oi
		if im < 0 or int(opz[oi]["netta"]) > int(opz[im]["netta"]):
			im = oi
	if in_simulazione:
		if ic >= 0:
			da_valutare.append(ic)
		if im >= 0 and im != ic:
			da_valutare.append(im)
	else:
		da_valutare = range(opz.size())
	var verso_sim: Dictionary = Navigazione.distanze_verso(bers) if in_simulazione else {}
	for oi in da_valutare:
		var dd := r.destinazioni(i, oi, verso_sim)
		dest_cache[oi] = dd
		if not dd.has(bers):
			continue
		var info: Dictionary = dd[bers]
		var per := int(info["pericoli"])
		var paga := aqua >= costo_finao * per
		if ha_vela and "aerofren" in str(info["via"]):
			continue
		var v: float = float(info["carb"]) + per * (2.0 if paga else 30.0)
		if v < bv:
			bv = v
			best = {"t": "muovi", "opz": oi, "dest": bers, "finao": per > 0 and paga}
	if not best.is_empty() and bv < 30.0:
		return best
	# 2) niente voli lunghi in stagione rossa (fasce di radiazione +2, brillamenti) né partenze senza carburante
	if r.stagione() == "rosso" and pos == Dati.leo and not in_simulazione:
		return {}
	if pos == Dati.leo and not in_simulazione:
		if serbatoi_minimi(r, i, bers) != 0:
			return {}
		# si parte solo con robonauta e raffineria funzionanti a bordo
		if not bool(piano(r, i, razzo["carte"])["completo"]):
			return {}
	# 3) avvicinamento: tappa che lascia carburante sufficiente per il resto del viaggio con il propulsore di crociera
	var verso := Navigazione.distanze_verso(bers)
	var cur: float = verso.get(pos, 99.0)
	best = {}
	bv = INF
	for oi in da_valutare:
		var o: Dictionary = opz[oi]
		if float(o["consumo"]) > crociera * 1.6 and int(o["netta"]) < 3:
			continue
		var dests: Dictionary = dest_cache[oi]
		for n in dests:
			var info: Dictionary = dests[n]
			var resto: float = verso.get(int(n), 99.0)
			if resto >= cur:
				continue
			var per := int(info["pericoli"])
			var paga := aqua >= costo_finao * per
			if ha_vela and "aerofren" in str(info["via"]):
				continue
			var rimane: int = carb - int(info["carb"])
			if float(rimane) < (resto + 0.5) * crociera:
				continue
			var costo: float = resto * 2.0 + float(info["carb"]) * 0.15 + float(per) * (1.5 if paga else 15.0)
			if costo < bv:
				bv = costo
				best = {"t": "muovi", "opz": oi, "dest": int(n), "finao": per > 0 and paga}
	return best


## il viaggio non riesce più: atterra su un sito raggiungibile in questo turno dove rifornirsi (o da prospettare)
static func _sosta_rifornimento(r: Regole, i: int) -> Dictionary:
	var raz = r.pila(i, "razzo")
	var isru := 9
	for pf in r.piattaforme(i, "razzo"):
		isru = min(isru, int(pf["isru"]))
	var aqua := int(r.g(i)["aqua"])
	var costo_finao := 3 if r.privilegio(i) == "finao3" else 4
	var best := {}
	var bv := INF
	var opz := r.opzioni_razzo(i)
	for oi in opz.size():
		var dd := r.destinazioni(i, oi)
		for n in dd:
			var nd: Dictionary = Dati.nodi[int(n)]
			if not nd.has("sito") or int(n) == int(raz["pos"]):
				continue
			var info: Dictionary = dd[n]
			if not info.get("atterrato", false):
				continue
			var st := r.sito_info(int(n))
			var fab_mia: bool = st["fab"] and int(st["claim"]) == i
			var idr := r.idratazione(i, int(n))
			if idr < isru and not fab_mia:
				continue
			var per := int(info["pericoli"])
			if per * costo_finao > aqua:
				continue
			var v: float = float(info["carb"]) - (idr - isru) * 2.0 - (10.0 if fab_mia else 0.0)
			if _bersaglio_valido(r, i, int(n)) and int(st["claim"]) < 0:
				v -= 3.0
			if v < bv:
				bv = v
				best = {"t": "muovi", "opz": oi, "dest": int(n), "finao": per > 0}
	if not best.is_empty():
		var mem: Dictionary = r.g(i)["ia_mem"]
		if _bersaglio_valido(r, i, int(best["dest"])):
			mem["bersaglio"] = int(best["dest"])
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

## operazione per fare soldi senza sprecare carte utili (guida ufficiale W2: ricerca e rivendita, reddito)
static func _fai_soldi(r: Regole, i: int) -> Dictionary:
	var p := r.g(i)
	var inu := inutili(r, i)
	if not inu.is_empty():
		return {"t": "op_mercato", "id": inu[0]}
	# una carta presa a 0 all'asta si rivende a 3 (se un altro la vuole, paga noi)
	if not r.limite_accademico(i) and p["mano"].size() <= 2:
		var mz: String = Dati.MAZZI[(int(r.s["anno"]) + i) % Dati.MAZZI.size()]
		if not r.s["mazzi"][mz].is_empty():
			return {"t": "op_asta", "mazzo": mz, "offerta": 0}
	return {"t": "op_reddito"}


## stima dei serbatoi per la missione che si farebbe con il kit (per sapere quanti Aqua mettere da parte)
static func stima_serbatoi(r: Regole, i: int) -> int:
	var prof := profilo_spinta(r, i)
	var cr: float = float(prof["crociera"])
	if cr > 50.0:
		return 10
	# missione tipica verso un vicino sito: 4 accensioni più margine; in passi, poi in serbatoi (circa uno per passo sotto massa 12)
	return int(clamp(ceil(cr * 4.0 + 2.0), 4, 14))

static func _lancio_utile(r: Regole, i: int, tutto: bool) -> Dictionary:
	var p := r.g(i)
	var inu := inutili(r, i)
	var lancio := []
	var costo := 0
	var tot := 0
	for id in p["mano"]:
		if id in inu:
			continue
		var o_l := "h" if Dati.carte[id]["mazzo"] == "radiator" else "l"
		var ms := Dati.massa({"c": id, "l": "w", "o": o_l})
		tot += ms
		if costo + ms <= int(p["aqua"]):
			lancio.append({"id": id, "o": o_l})
			costo += ms
	if lancio.is_empty():
		return {}
	# per una missione si lancia tutto insieme (un solo lancio per missione)
	if tutto and costo < tot:
		return {}
	return {"t": "op_lancio", "carte": lancio}

static func _operazione_economica(r: Regole, i: int, bers: int) -> Dictionary:
	var p := r.g(i)
	var razzo = r.pila(i, "razzo")
	var rientra: bool = bool(p.get("ia_mem", {}).get("rientro", false))
	var in_leo: bool = razzo == null or int(razzo["pos"]) == Dati.leo or rientra
	# A) kit già in orbita: si mettono da parte gli Aqua per il carburante
	if in_leo and kit_completo(r, i, true):
		var impossibile := bers < 0
		var q_b := 0
		if rientra:
			impossibile = false
		elif bers >= 0 and razzo != null:
			q_b = serbatoi_minimi(r, i, bers)
			impossibile = q_b < 0
		# un propulsore migliore si cerca solo se il viaggio è impossibile o il carburante è già coperto
		if (impossibile or int(p["aqua"]) >= q_b + 4) and not r.limite_accademico(i) and guadagno_mazzo(r, i, "thruster") > 0.4:
			# con gli Aqua fermi si apre l'asta con un'offerta vera, così gli altri non la portano via a zero
			var off := 0
			if impossibile:
				off = clamp(int(p["aqua"]) - 6, 0, 5)
			return {"t": "op_asta", "mazzo": "thruster", "offerta": off}
		# propulsori migliori già in mano: in orbita
		if impossibile:
			var l0 := _lancio_utile(r, i, false)
			if not l0.is_empty():
				return l0
		return _fai_soldi(r, i)
	# B) kit completo contando la mano: un solo lancio con tutto il necessario
	if in_leo and kit_completo(r, i):
		# un solo lancio per missione (guida W2), e solo con gli Aqua anche per il carburante:
		# carte ferme in LEO ad aspettare il carburante finiscono sotto le esplosioni sulla rampa
		var l := _lancio_utile(r, i, true)
		if not l.is_empty():
			var costo_l := 0
			for x in l["carte"]:
				costo_l += Dati.massa({"c": x["id"], "l": "w", "o": x["o"]})
			if int(p["aqua"]) >= costo_l + stima_serbatoi(r, i) / 8:
				return l
		return _fai_soldi(r, i)
	# C) mano piena: in orbita le carte utili, altrimenti via la meno utile
	if r.limite_accademico(i) or p["mano"].size() >= 3:
		if in_leo:
			var l2 := _lancio_utile(r, i, false)
			if not l2.is_empty() and r.limite_accademico(i):
				return l2
		if r.limite_accademico(i):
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
	# D) asta (offerta 0: chi apre vince le parità) sul mazzo che rende il kit più pronto
	if not r.limite_accademico(i):
		var bm := ""
		var bg := 0.4
		for m in Dati.MAZZI:
			var gm := guadagno_mazzo(r, i, m)
			if gm > bg:
				bg = gm
				bm = m
		if bm != "":
			return {"t": "op_asta", "mazzo": bm, "offerta": 0}
	# E) soldi
	return _fai_soldi(r, i)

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
	var g := guadagno_carta(r, i, id)
	var massimo := 0
	var aq := int(r.g(i)["aqua"])
	# con il kit completo gli Aqua servono per lancio e carburante: offerte solo per guadagni grossi
	var soglia := 2.0 if kit_completo(r, i) else 1.0
	if g >= soglia:
		massimo = min(aq - 3, int(round(g)))
		# Aqua in abbondanza (oltre il carburante tipico): si offre di più per le carte che servono davvero
		var riserva := stima_serbatoi(r, i) + 8
		if aq > riserva:
			massimo = min(aq - riserva, int(round(g * 1.5)) + 1)
	var minimo := r.minimo_asta(i)
	if minimo <= massimo:
		return {"t": "offerta", "valore": minimo}
	return {"t": "passa"}
