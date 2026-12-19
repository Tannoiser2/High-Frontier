class_name Comandi
extends RefCounted
## Elenco delle azioni possibili per un giocatore, con testo in italiano e azione pronta da applicare.
## Ogni voce: {g: gruppo, t: testo, a: azione (o vuoto), par: parametro da chiedere ("offerta", "n"), max, min, id: chiave unica}

static func elenco(r: Regole, p: int) -> Array:
	var out := []
	var s := r.s
	if s["fine"]:
		return out
	if s["fase"] == "asta":
		var a: Dictionary = s["asta"]
		if int(a["turno"]) == p:
			var m := r.minimo_asta(p)
			out.append({"g": "Asta", "t": "Offri (minimo %d Aqua)" % m, "a": {"t": "offerta"}, "par": "valore", "min": m, "max": int(r.g(p)["aqua"]), "id": "offri"})
			out.append({"g": "Asta", "t": "Passa", "a": {"t": "passa"}, "id": "passa"})
		return out
	if not r.turno_di(p):
		return out
	var t: Dictionary = s["turno"]
	var g := r.g(p)
	# ---------------------------------------------------- movimento
	var razzo = r.pila(p, "razzo")
	if razzo != null and not t["mosso"]:
		var opz := r.opzioni_razzo(p)
		for i in opz.size():
			var o: Dictionary = opz[i]
			out.append({"g": "Movimento", "t": "Accendi %s — spinta %d, consumo %s" % [o["testo"], o["netta"], r._testo_cons(o["consumo"])],
				"a": {"t": "scegli_spinta", "opz": i}, "id": "sp%d" % i})
	# ---------------------------------------------------- operazioni
	if not t["op"]:
		out.append({"g": "Operazione", "t": "Reddito: +1 Aqua", "a": {"t": "op_reddito"}, "id": "reddito"})
		if not r.limite_accademico(p):
			for m in Dati.MAZZI:
				if s["mazzi"][m].is_empty():
					continue
				var top: String = s["mazzi"][m][0]
				out.append({"g": "Operazione", "t": "Asta: %s (%s)" % [Testi.nome_carta(Dati.carte[top]["w"]["nome"]), Dati.NOME_MAZZO1[m]],
					"a": {"t": "op_asta", "mazzo": m}, "par": "offerta", "min": 0, "max": int(g["aqua"]), "id": "asta_" + m, "carta": top})
		for id in g["mano"]:
			out.append({"g": "Operazione", "t": "Vendi %s: +3 Aqua" % Testi.nome_carta(Dati.carte[id]["w"]["nome"]), "a": {"t": "op_mercato", "id": id}, "id": "vendi_" + id, "carta": id})
		for c in r.pila(p, "leo")["carte"]:
			if c.get("l", "w") == "b" and not c.get("crew", false):
				var sp: String = Dati.carte[c["c"]]["b"]["spec"]
				out.append({"g": "Operazione", "t": "Vendi in LEO %s (lato nero): +%d Aqua" % [Dati.nome_carta(c), r.prezzo(sp)], "a": {"t": "op_mercato", "uid": c["u"]}, "id": "vendiu%d" % c["u"]})
		var tot := 0
		var tutte := []
		for id in g["mano"]:
			var cc := {"c": id, "l": "w", "o": "l"}
			var ms := Dati.massa(cc)
			if ms <= int(g["aqua"]):
				out.append({"g": "Operazione", "t": "Lancia in LEO %s: %d Aqua" % [Testi.nome_carta(Dati.carte[id]["w"]["nome"]), ms], "a": {"t": "op_lancio", "carte": [{"id": id, "o": "l"}]}, "id": "lancia_" + id, "carta": id})
				if Dati.carte[id]["mazzo"] == "radiator":
					var ch := {"c": id, "l": "w", "o": "h"}
					if Dati.massa(ch) <= int(g["aqua"]):
						out.append({"g": "Operazione", "t": "Lancia %s sul lato pesante (%d therm): %d Aqua" % [Testi.nome_carta(Dati.carte[id]["w"]["nome"]), Dati.therm_forniti(ch), Dati.massa(ch)], "a": {"t": "op_lancio", "carte": [{"id": id, "o": "h"}]}, "id": "lanciah_" + id})
			tot += ms
			tutte.append({"id": id, "o": "l"})
		if tutte.size() > 1 and tot <= int(g["aqua"]):
			out.append({"g": "Operazione", "t": "Lancia tutta la mano in LEO: %d Aqua" % tot, "a": {"t": "op_lancio", "carte": tutte}, "id": "lancia_tutte"})
		for k in ["razzo", "av1", "av2"]:
			var pl = r.pila(p, k)
			if pl == null:
				continue
			var n: int = int(pl["pos"])
			var nd: Dictionary = Dati.nodi[n]
			if nd.has("sito"):
				var best := -1
				for pf in r.piattaforme(p, k):
					var v := r._isru_modificato(p, k, int(pf["isru"]), n)
					if best < 0 or v < best:
						best = v
				if best >= 0:
					var q := 1 + r.idratazione(p, n) - best
					if q > 0:
						out.append({"g": "Operazione", "t": "Rifornimento ISRU sulla %s: +%d serbatoi d'acqua" % [Regole.NOME_PILA[k], q], "a": {"t": "op_rifornimento", "pila": k, "tipo": "isru", "dest": k, "carburante": k == "razzo"}, "id": "isru_" + k})
				var si := r.sito_info(n)
				if si["fab"] and int(si["claim"]) == p:
					out.append({"g": "Operazione", "t": "Rifornimento in fabbrica sulla %s: +7 serbatoi" % Regole.NOME_PILA[k], "a": {"t": "op_rifornimento", "pila": k, "tipo": "fabbrica", "dest": k, "carburante": k == "razzo"}, "id": "fab_" + k})
				# prospezione
				if true:
					for pf in r.piattaforme(p, k):
						var siti := r.siti_prospettabili(p, k, pf)
						for m in siti:
							out.append({"g": "Operazione", "t": "Prospezione di %s (%s %s %d)" % [Dati.nome_nodo(m), Dati.nome_carta(pl["carte"][pf["j"]]), pf["tipo"], pf["isru"]],
								"a": {"t": "op_prospezione", "pila": k, "carta": pf["u"], "tipo": pf["tipo"], "siti": [m]}, "id": "pro_%s_%d_%d" % [k, pf["u"], m]})
						if pf["tipo"] == "raygun" and siti.size() > 1:
							out.append({"g": "Operazione", "t": "Prospezione raygun di tutti i %d siti a portata" % siti.size(), "a": {"t": "op_prospezione", "pila": k, "carta": pf["u"], "tipo": "raygun", "siti": siti}, "id": "pro_tutti_%s" % k})
				if int(si["claim"]) == p and not si["fab"]:
					out.append({"g": "Operazione", "t": "Industrializza %s con la %s" % [Dati.nome_nodo(n), Regole.NOME_PILA[k]], "a": {"t": "op_industria", "pila": k}, "id": "ind_" + k})
				# consegna
				if si["fab"]:
					for c in pl["carte"]:
						if c.get("l", "w") == "b" and not c.get("crew", false):
							var costo := r.costo_consegna(n)
							out.append({"g": "Operazione", "t": "Consegna in LEO %s (%d serbatoi della pila)" % [Dati.nome_carta(c), costo], "a": {"t": "op_consegna", "carta": c["u"]}, "id": "cons%d" % c["u"]})
			if k == "razzo" and nd.get("hz", "") == "aero":
				out.append({"g": "Operazione", "t": "Raccogli atmosfera (mangia-aria) con il razzo", "a": {"t": "op_rifornimento", "pila": "razzo", "tipo": "aria"}, "id": "aria"})
		for n in r.fabbriche_di(p):
			var sp: String = Dati.nodi[n]["sito"]["sp"]
			for id in g["mano"]:
				if Dati.carte[id]["b"].get("spec", "") == sp:
					out.append({"g": "Operazione", "t": "Produci %s (lato nero) a %s" % [Testi.nome_carta(Dati.carte[id]["b"]["nome"]), Dati.nome_nodo(n)], "a": {"t": "op_produzione", "id": id, "sito": n, "o": "l"}, "id": "prod_%s_%d" % [id, n], "carta": id})
	# ---------------------------------------------------- azioni gratuite
	var pile := {}
	for k in Regole.PILE:
		var pl = r.pila(p, k)
		if pl != null:
			pile[k] = pl
	for k in pile:
		var pl: Dictionary = pile[k]
		var n: int = int(pl["pos"])
		var dest := []
		for k2 in Regole.PILE:
			if k2 == k:
				continue
			var q = r.pila(p, k2)
			if q != null and int(q["pos"]) == n:
				dest.append(k2)
			elif q == null and k2 != "leo":
				dest.append(k2)
		if n == Dati.leo and k != "leo" and not "leo" in dest:
			dest.append("leo")
		for c in pl["carte"]:
			for k2 in dest:
				out.append({"g": "Azioni gratuite", "t": "Sposta %s: %s → %s" % [Dati.nome_carta(c), Regole.NOME_PILA[k], Regole.NOME_PILA[k2]],
					"a": {"t": "trasferisci", "da": k, "a": k2, "carte": [c["u"]], "ft": 0}, "id": "tr_%d_%s" % [c["u"], k2]})
		if pl["carte"].size() > 1:
			for k2 in dest:
				var uids := []
				for c in pl["carte"]:
					uids.append(c["u"])
				out.append({"g": "Azioni gratuite", "t": "Sposta tutte le carte: %s → %s" % [Regole.NOME_PILA[k], Regole.NOME_PILA[k2]], "a": {"t": "trasferisci", "da": k, "a": k2, "carte": uids, "ft": 0}, "id": "trt_%s_%s" % [k, k2]})
		var serb: int = int(g["aqua"]) if k == "leo" else int(pl.get("ft", 0))
		if serb > 0:
			for k2 in dest:
				if k2 == "razzo":
					out.append({"g": "Azioni gratuite", "t": "Carica serbatoi come carburante nel razzo (da %s)" % Regole.NOME_PILA[k], "a": {"t": "trasferisci", "da": k, "a": "razzo", "carte": [], "carburante": true}, "par": "ft", "min": 1, "max": serb, "id": "carb_" + k})
				out.append({"g": "Azioni gratuite", "t": "Sposta serbatoi: %s → %s" % [Regole.NOME_PILA[k], Regole.NOME_PILA[k2]], "a": {"t": "trasferisci", "da": k, "a": k2, "carte": []}, "par": "ft", "min": 1, "max": serb, "id": "ft_%s_%s" % [k, k2]})
		if pl.get("glitch", false):
			out.append({"g": "Azioni gratuite", "t": "Ripara il guasto della %s" % Regole.NOME_PILA[k], "a": {"t": "ripara", "pila": k}, "id": "rip_" + k})
		for c in pl["carte"]:
			if c.get("crew", false) and Dati.nodi[n].has("sito"):
				var z := int(Dati.nodi[n]["z"])
				if s["glorie"][z]["stato"] == "mappa" and int(c.get("g", -1)) < 0 and not r.sito_info(n).get("umani_prima", false):
					out.append({"g": "Azioni gratuite", "t": "Carica la Gloria di %s" % Dati.ZONE[z], "a": {"t": "gloria", "carta": c["u"]}, "id": "gloria"})
				var si := r.sito_info(n)
				if si["fab"] and int(si["claim"]) == p and not si["col"]:
					out.append({"g": "Azioni gratuite", "t": "Fonda una colonia su %s (l'equipaggio torna in LEO)" % Dati.nome_nodo(n), "a": {"t": "colonia", "carta": c["u"]}, "id": "colonia"})
				if int(si["claim"]) >= 0 and int(si["claim"]) != p and not si["fab"] and r.puo_reato(p, n):
					out.append({"g": "Azioni gratuite", "t": "Salta il claim avversario su %s (reato)" % Dati.nome_nodo(n), "a": {"t": "salto_claim", "sito": n}, "id": "salto"})
				for m in Dati.vicini_buggy.get(n, []):
					out.append({"g": "Azioni gratuite", "t": "The Martian: porta l'equipaggio su strada a %s" % Dati.nome_nodo(m), "a": {"t": "martian", "carta": c["u"], "sito": m}, "id": "mart%d" % m})
	if razzo != null:
		if int(razzo.get("ft", 0)) > 0:
			out.append({"g": "Azioni gratuite", "t": "Serbatoi a bordo → carburante", "a": {"t": "serbatoi", "verso": "carb"}, "par": "n", "min": 1, "max": int(razzo["ft"]), "id": "s2c"})
		if r.carburante(p) > 0 and razzo.get("grado", "blu") != "grigio":
			out.append({"g": "Azioni gratuite", "t": "Carburante → serbatoi a bordo", "a": {"t": "serbatoi", "verso": "ft"}, "par": "n", "min": 1, "max": 8, "id": "c2s"})
		if Dati.nodi[int(razzo["pos"])].has("sito"):
			out.append({"g": "Azioni gratuite", "t": "Carica sporcizia (regolite) come carburante", "a": {"t": "sporco"}, "par": "n", "min": 1, "max": 12, "id": "sporco"})
		if r.privilegio(p) == "mooncable" and int(razzo["pos"]) == Dati.leo and not t["mooncable"]:
			out.append({"g": "Azioni gratuite", "t": "Mooncable: sporcizia gratis in LEO", "a": {"t": "mooncable"}, "id": "moon"})
		out.append({"g": "Azioni gratuite", "t": "Trasforma il razzo in avamposto", "a": {"t": "in_avamposto"}, "id": "inav"})
	for id in g["mano"]:
		out.append({"g": "Azioni gratuite", "t": "Scarta %s in fondo al mazzo" % Testi.nome_carta(Dati.carte[id]["w"]["nome"]), "a": {"t": "scarta", "id": id}, "id": "scarta_" + id, "carta": id})
	out.append({"g": "Turno", "t": "Fine turno", "a": {"t": "fine_turno"}, "id": "fine"})
	return out
